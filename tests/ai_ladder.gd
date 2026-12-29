extends SceneTree
## CPU ladder harness and benchmark. Slow; run by hand, not part of run_tests.gd.
##
## Ladder: plays first-to-N-KO matches between CPU levels (and characters) and
## prints the win-rate matrix plus telemetry per level. Each level should beat
## the one below it at least 60% of the time.
##   Godot --headless --path . --fixed-fps 60 --script res://tests/ai_ladder.gd -- --matches=20
## Options: --levels=1,2,...,9  --pairs=adjacent|all|vs:<level>  --characters=puma,rhino
##   --stages=amazon,tokyo (taken in turn; every one by default)  --no-hazards
##   --stocks=3  --minutes=6  --seed=1  --quiet  --log-sd (print the frames before
##   each self-destruct)  --log-plans (print each recovery plan)  --only=<match>
##   (replay one match of each pair)
## Several processes can split the work, e.g. one per --levels=4,5.
##
## Balance: every character against every other one on every stage in turn, both
## at --level=9, with win rates per character and self-destructs per stage.
##   Godot --headless --path . --fixed-fps 60 --script res://tests/ai_ladder.gd -- --balance --rounds=2 --shard=1/4
##   (--focus=toast,huss plays only the pairs with one of these; --log-moves prints
##   each move's uses, hits, damage and KOs)
## Each match prints a RESULT line, so shards can be added up.
##
## Benchmark: CPU level 9 vs level 9, timing every CpuController.poll().
##   Godot --headless --path . --fixed-fps 60 --script res://tests/ai_ladder.gd -- --bench --frames=10000

const STAGES_DIR := "res://stages/"
const FIGHTER := preload("res://fighters/fighter.tscn")
const ROSTER_DIR := "res://fighters/roster/"


## Times every poll of the wrapped controller.
class TimedController extends FighterController:
	var inner: FighterController
	var samples := PackedInt32Array()

	func _init(p_inner: FighterController) -> void:
		inner = p_inner

	func poll(fighter: Fighter) -> InputFrame:
		var start := Time.get_ticks_usec()
		var input := inner.poll(fighter)
		samples.append(Time.get_ticks_usec() - start)
		return input


## The match loop (as in Match, without visuals or UI).
class LadderWorld extends Node3D:
	var stage: Stage
	var fighters: Array[Fighter] = []
	var ai_world: AiWorld
	var frame := 0

	func step() -> void:
		frame += 1
		for fighter in fighters:
			fighter.tick()
		HitResolver.resolve(fighters, SmashFormulas.ONE_ON_ONE_DAMAGE)
		if stage.hazard:
			stage.hazard.step(fighters, SmashFormulas.ONE_ON_ONE_DAMAGE)
		for fighter in fighters:
			if not fighter.state is KOState and fighter.is_outside_blast_zone(stage.blast_zone):
				fighter.knock_out()
		ai_world.capture()


## Per-level results.
class LevelStats:
	var wins := 0
	var games := 0
	var self_destructs := 0
	var falls := 0
	var hazard_hits := 0
	var frames := 0
	var telemetry := CpuTelemetry.new()


var _options := {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_options = _parse(OS.get_cmdline_user_args())
	if _options.has("bench"):
		await _bench()
	elif _options.has("balance"):
		await _balance()
	else:
		await _ladder()
	quit()


func _parse(args: PackedStringArray) -> Dictionary:
	var options := {}
	for arg in args:
		var pair := arg.trim_prefix("--").split("=", true, 1)
		options[pair[0]] = pair[1] if pair.size() > 1 else "true"
	return options


func _option(name: String, fallback: String) -> String:
	return String(_options.get(name, fallback))


func _roster(names: PackedStringArray) -> Array[FighterData]:
	var result: Array[FighterData] = []
	for name in names:
		var path := ROSTER_DIR + "%s/%s.tres" % [name, name]
		if ResourceLoader.exists(path):
			result.append(load(path) as FighterData)
		else:
			push_error("No roster character '%s'" % name)
	return result


## The names in option [param name], or every folder in [param dir].
func _names(name: String, dir: String) -> PackedStringArray:
	if _options.has(name):
		return _option(name, "").split(",", false)
	var names: PackedStringArray = []
	for folder in DirAccess.get_directories_at(dir):
		if ResourceLoader.exists(dir + "%s/%s.tres" % [folder, folder]):
			names.append(folder)
	return names


func _make_world(stage_name: String) -> LadderWorld:
	var world := LadderWorld.new()
	# Physics processing stays off: the harness steps worlds itself, one
	# simulation frame per physics frame.
	root.add_child(world)
	world.stage = (load(STAGES_DIR + "%s/%s.tscn" % [stage_name, stage_name]) as PackedScene).instantiate() as Stage
	world.add_child(world.stage)
	if world.stage.hazard:
		world.stage.hazard.enabled = not _options.has("no-hazards")
	world.ai_world = AiWorld.new(world.stage, world.fighters)
	return world


func _add_cpu(world: LadderWorld, data: FighterData, index: int, level: int, seed: int) -> CpuController:
	var fighter := FIGHTER.instantiate() as Fighter
	fighter.data = data
	fighter.player_slot = index + 1
	fighter.stage = world.stage
	world.add_child(fighter)
	fighter.spawn(world.stage.spawn_point(index))
	fighter.facing = 1 if index == 0 else -1
	var cpu := CpuController.new(level)
	cpu.setup(world.ai_world, CpuController.seed_for(seed, index), data.cpu_profile)
	fighter.controller = cpu
	world.fighters.append(fighter)
	return cpu


## Plays one match; returns the winner's index (or -1 for a draw) and fills [param stats].
func _play(levels: Array[int], characters: Array[FighterData], seed: int, stats: Array[LevelStats], stage_name: String) -> int:
	var world := _make_world(stage_name)
	var cpus: Array[CpuController] = []
	for i in 2:
		cpus.append(_add_cpu(world, characters[i], i, levels[i], seed))
	var stocks := int(_option("stocks", "3"))
	var limit := int(float(_option("minutes", "6")) * 60.0 * 60.0)
	# A KO is a self-destruct when the fighter stood on the stage or held a
	# ledge after the last hit it took: it went offstage on its own.
	var safe_since_hit := [true, true]
	var self_destructs := [0, 0]
	var hazard_hits := [0, 0]
	var log_sd := _options.has("log-sd")
	# Move name -> [uses, hits, damage, KOs], per fighter. The KO goes to the last move that hit.
	var moves: Array[Dictionary] = [{}, {}]
	var last_hit: Array[String] = ["", ""]
	var entered := [-1, -1]
	CpuController.debug_log = _options.has("log-plans")
	var history: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray()]
	for i in 2:
		var index := i
		var fighter := world.fighters[i]
		fighter.hit_taken.connect(func(info: HitInfo) -> void:
			if not info.shielded:
				safe_since_hit[index] = false
				hazard_hits[index] += int(info.attacker_name != characters[1 - index].display_name)
				last_hit[index] = info.move_name
				_count(moves[1 - index], info.move_name, Vector4(0.0, 1.0, info.damage, 0.0)))
		fighter.knocked_out.connect(func(_f: Fighter) -> void:
			if not safe_since_hit[index]:
				_count(moves[1 - index], last_hit[index], Vector4(0.0, 0.0, 0.0, 1.0))
			if safe_since_hit[index]:
				self_destructs[index] += 1
				if log_sd:
					print("SELF-DESTRUCT lv%d %s on %s (seed %d, frame %d):\n%s" % [levels[index], characters[index].display_name, stage_name,
							seed, world.frame, "\n".join(history[index].slice(-int(_option("log-frames", "150"))))]))
	while world.frame < limit and world.fighters[0].falls < stocks and world.fighters[1].falls < stocks:
		await physics_frame
		world.step()
		for i in 2:
			var f := world.fighters[i]
			if f.hitlag_frames == 0 and (f.grounded and not (f.state is HitstunState or f.state is KnockdownState) \
					or f.state is LedgeHangState or f.state is RespawnState):
				safe_since_hit[i] = true
			var attack := f.current_attack()
			if attack and f.state_entered != entered[i]:
				_count(moves[i], attack.move.display_name, Vector4(1.0, 0.0, 0.0, 0.0))
			entered[i] = f.state_entered
		if log_sd:
			for i in 2:
				var f := world.fighters[i]
				var cpu := cpus[i]
				history[i].append("%d %s f%d (%.0f,%.0f) face%d v(%.2f,%.2f) j%d dodge%s | %s %s [%s] %s" % [world.frame,
						f.state.state_name(), f.state.frame, Units.to_units(f.global_position.x),
						Units.to_units(f.global_position.y), f.facing, f.velocity_self.x, f.velocity_self.y, f.jumps_used,
						"x" if f.air_dodge_used else "-", cpu.situation.situation_name() if cpu.situation else &"-",
						cpu.tactic, cpu.plan.label, cpu.plan.describe()])
				if history[i].size() > 400:
					history[i] = history[i].slice(-300)
	var a := world.fighters[0]
	var b := world.fighters[1]
	var winner := -1
	if a.falls != b.falls:
		winner = 0 if a.falls < b.falls else 1
	elif absf(a.percent - b.percent) > 0.5:
		winner = 0 if a.percent < b.percent else 1
	for i in 2:
		var s := stats[i]
		s.games += 1
		s.wins += 1 if winner == i else 0
		s.self_destructs += self_destructs[i]
		s.falls += world.fighters[i].falls
		s.hazard_hits += hazard_hits[i]
		s.frames += world.frame
		s.telemetry.merge(cpus[i].telemetry)
	if _options.has("log-moves"):
		for i in 2:
			for move: String in moves[i]:
				var c: Vector4 = moves[i][move]
				print("MOVE\t%s\t%s\t%d\t%d\t%.1f\t%d" % [characters[i].species, move, c.x, c.y, c.z, c.w])
	world.free()
	return winner


func _count(moves: Dictionary, move: String, add: Vector4) -> void:
	moves[move] = moves.get(move, Vector4.ZERO) + add


## Every pair of characters, on the stages in turn. Shards take every n-th match.
func _balance() -> void:
	var names := _names("characters", ROSTER_DIR)
	var roster := _roster(names)
	var stages := _names("stages", STAGES_DIR)
	var level := int(_option("level", "9"))
	var shard := _option("shard", "1/1").split("/")
	var wins: Dictionary[String, Vector2i] = {}
	var match_number := -1
	var focus := _option("focus", "").split(",", false)
	for round in int(_option("rounds", "1")):
		for i in roster.size():
			for j in range(i + 1, roster.size()):
				if not focus.is_empty() and not focus.has(names[i]) and not focus.has(names[j]):
					continue
				match_number += 1
				if match_number % int(shard[1]) != int(shard[0]) - 1:
					continue
				# Sides alternate, and a pair meets on another stage each round.
				var order: Array[int] = [i, j]
				if (i + j + round) % 2 == 1:
					order = [j, i]
				var stage_name := stages[(match_number + round * 3) % stages.size()]
				var stats: Array[LevelStats] = [LevelStats.new(), LevelStats.new()]
				var winner := await _play([level, level], [roster[order[0]], roster[order[1]]],
						int(_option("seed", "1")) * 1000 + match_number, stats, stage_name)
				for side in 2:
					var name := names[order[side]]
					wins[name] = wins.get(name, Vector2i.ZERO) + Vector2i(int(winner == side), 1)
				print("RESULT %s %s %s %d falls %d %d sd %d %d hazard %d %d frames %d" % [stage_name, names[order[0]], names[order[1]],
						winner, stats[0].falls, stats[1].falls, stats[0].self_destructs, stats[1].self_destructs,
						stats[0].hazard_hits, stats[1].hazard_hits, stats[0].frames])
	for name in wins:
		print("%s won %d of %d" % [name, wins[name].x, wins[name].y])


func _ladder() -> void:
	var levels: Array[int] = []
	for value in _option("levels", "1,2,3,4,5,6,7,8,9").split(","):
		levels.append(int(value))
	var characters := _roster(_option("characters", "puma,rhino").split(","))
	var stages := _names("stages", STAGES_DIR)
	var matches := int(_option("matches", "10"))
	var base_seed := int(_option("seed", "1"))
	var pairs: Array[Vector2i] = []
	var mode := _option("pairs", "adjacent")
	for i in levels.size():
		for j in range(i + 1, levels.size()):
			if mode == "all" or (mode == "adjacent" and j == i + 1):
				pairs.append(Vector2i(levels[i], levels[j]))
			elif mode.begins_with("vs:") and (levels[i] == int(mode.substr(3)) or levels[j] == int(mode.substr(3))):
				pairs.append(Vector2i(levels[i], levels[j]))
	var per_level := {}
	var matrix := {}
	for level in levels:
		per_level[level] = LevelStats.new()
	var started := Time.get_ticks_msec()
	for pair in pairs:
		var wins_high := 0
		var decided := 0
		for m in matches:
			if _options.has("only") and m != int(_option("only", "0")):
				continue
			# Alternate characters and sides so neither has an edge.
			var high_first := m % 2 == 0
			var order: Array[int] = [pair.x, pair.y]
			if high_first:
				order = [pair.y, pair.x]
			var chars: Array[FighterData] = [characters[(m / 2) % characters.size()],
					characters[(m / 2 + 1) % characters.size()]]
			var stats: Array[LevelStats] = [LevelStats.new(), LevelStats.new()]
			var winner := await _play(order, chars, base_seed * 1000 + m * 7 + pair.x * 101 + pair.y, stats,
					stages[m % stages.size()])
			for i in 2:
				var target: LevelStats = per_level[order[i]]
				target.wins += stats[i].wins
				target.games += stats[i].games
				target.self_destructs += stats[i].self_destructs
				target.falls += stats[i].falls
				target.frames += stats[i].frames
				target.telemetry.merge(stats[i].telemetry)
			if winner >= 0:
				decided += 1
				if order[winner] == pair.y:
					wins_high += 1
			if not _options.has("quiet"):
				print("  lv%d (%s) vs lv%d (%s): %s" % [order[0], chars[0].display_name, order[1], chars[1].display_name,
						"draw" if winner < 0 else "lv%d wins" % order[winner]])
		matrix[pair] = [wins_high, matches]
		print("lv%d beats lv%d in %d/%d (%.0f%%)" % [pair.y, pair.x, wins_high, matches, 100.0 * wins_high / maxi(matches, 1)])
	print("\nwin rate of the higher level, per pair:")
	for pair in pairs:
		var result: Array = matrix[pair]
		print("  %d > %d : %3.0f%%  (%d/%d)" % [pair.y, pair.x, 100.0 * result[0] / maxi(result[1], 1), result[0], result[1]])
	print("\nper level: win%, self-destructs, falls/game, avg reaction, defends, shields, punishes, recoveries, edgeguards, techs, match length")
	for level in levels:
		var s: LevelStats = per_level[level]
		if s.games == 0:
			continue
		var t := s.telemetry
		print("  lv%d: %3.0f%%  SD %d  falls %.1f  react %.1f f  def %d  shield %d  punish %d  recover %d  edgeguard %d  tech %d  %.0f s" % [
				level, 100.0 * s.wins / s.games, s.self_destructs, float(s.falls) / s.games, t.average_reaction(),
				t.defends, t.shields, t.punish_attempts, t.recoveries, t.edgeguards, t.techs, s.frames / 60.0 / s.games])
		var moves: PackedStringArray = []
		for slot in t.moves:
			moves.append("%s %d" % [slot, t.moves[slot]])
		print("        moves: ", ", ".join(moves))
	print("\n%d matches in %.0f s" % [pairs.size() * matches, (Time.get_ticks_msec() - started) / 1000.0])


func _bench() -> void:
	var frames := int(_option("frames", "10000"))
	var level := int(_option("level", "9"))
	var characters := _roster(_option("characters", "puma,rhino").split(","))
	var world := _make_world(_names("stages", STAGES_DIR)[0])
	var timers: Array[TimedController] = []
	for i in 2:
		var cpu := _add_cpu(world, characters[i % characters.size()], i, level, 42)
		var timed := TimedController.new(cpu)
		world.fighters[i].controller = timed
		timers.append(timed)
	var started := Time.get_ticks_usec()
	for i in frames:
		await physics_frame
		world.step()
	var total := Time.get_ticks_usec() - started
	var samples := PackedInt32Array()
	for timer in timers:
		samples.append_array(timer.samples)
	samples.sort()
	var sum := 0
	for sample in samples:
		sum += sample
	var count := samples.size()
	print("CPU level %d vs %d, %d frames (%s)" % [level, level, frames, OS.get_name()])
	print("poll(): mean %.1f us, median %d us, p99 %d us, max %d us" % [float(sum) / count, samples[count / 2],
			samples[mini(count - 1, count * 99 / 100)], samples[count - 1]])
	print("whole frame (2 fighters, physics included): %.1f us" % (float(total) / frames))
	print("falls %d / %d" % [world.fighters[0].falls, world.fighters[1].falls])
	world.free()
