extends SceneTree
## Headless tests for the fighter simulation. Run with:
##   Godot --headless --path . --script res://tests/run_tests.gd
## Exits with code 1 if any check fails. The tests don't depend on each other:
## [code]-- --shard=1/4[/code] to [code]--shard=4/4[/code] split them over four processes,
## and [code]-- --only=ledge,stage[/code] runs those with one of these words in their names.
##
## Fighters are driven by scripted inputs on the real stage, so these tests
## check that stats produce the motion they describe (jump heights, speeds,
## fall speeds) and that combat follows the ported formulas.

## Fighters and a plain stage that only exist for the tests, so that tuning the
## real ones never changes what's measured here.
const CAT := preload("res://tests/fixtures/cat.tres")
const BEAR := preload("res://tests/fixtures/bear.tres")
const HORSE := preload("res://tests/fixtures/horse.tres")
const BULL := preload("res://tests/fixtures/bull.tres")
const BadNetwork := preload("res://tests/bad_network.gd")
const ROSTER_DIR := "res://fighters/roster/"
const STAGE := preload("res://tests/fixtures/meadow.tscn")
const AMAZON := preload("res://stages/amazon/amazon.tscn")
const FIGHTER := preload("res://fighters/fighter.tscn")

var _checks := 0
var _failures: PackedStringArray = []


## Plays back inputs from a function of the frame number (starting at 1).
class ScriptedController extends FighterController:
	var script_fn: Callable
	var frame := 0

	func _init(fn: Callable) -> void:
		script_fn = fn

	func poll(_fighter: Fighter) -> InputFrame:
		frame += 1
		var input: InputFrame = script_fn.call(frame)
		return input if input else InputFrame.new()


## Minimal match loop: tick, resolve hits, check blast zones, capture what
## CPUs see.
class TestWorld extends Node3D:
	var stage: Stage
	var fighters: Array[Fighter] = []
	var ai_world: AiWorld

	func _physics_process(_delta: float) -> void:
		for fighter in fighters:
			fighter.tick()
		HitResolver.resolve(fighters, SmashFormulas.ONE_ON_ONE_DAMAGE)
		if stage.hazard:
			stage.hazard.step(fighters, SmashFormulas.ONE_ON_ONE_DAMAGE)
		for fighter in fighters:
			if not fighter.state is KOState and fighter.is_outside_blast_zone(stage.blast_zone):
				fighter.knock_out()
			fighter.sync_visuals()
		ai_world.capture()


## Every ordered pair of [member roster], all standing on the same spot. Pairs
## tick together but hits resolve per pair, so they never touch each other.
class ReachWorld extends Node3D:
	var attackers: Array[Fighter] = []
	var victims: Array[Fighter] = []
	## Move frame on which each pair's attack connected (-1 = not yet).
	var hit_frames: PackedInt32Array = []

	func _physics_process(_delta: float) -> void:
		for i in attackers.size():
			attackers[i].tick()
			victims[i].tick()
			var attack := attackers[i].current_attack()
			if attack and hit_frames[i] < 0:
				HitResolver.resolve([attackers[i], victims[i]], SmashFormulas.ONE_ON_ONE_DAMAGE)
				if victims[i].last_hit or victims[i].state is GrabbedState:
					hit_frames[i] = attack.frame


## Two devices playing each other online through a [BadNetwork], each with its own
## copy of the fight, on a virtual clock.
class OnlinePair extends RefCounted:
	var network: BadNetwork
	var sessions: Array[RollbackSession] = []
	var inputs: Array[PackedInt32Array] = []
	var ticks := [0, 0]
	var now := 0.0
	## Per device: ticks that didn't advance the fight, frames replayed and the longest rollback.
	var waits := [0, 0]
	var replayed := [0, 0]
	var longest := [0, 0]

	func _init(p_network: BadNetwork, simulations: Array[FightSimulation], p_inputs: Array[PackedInt32Array]) -> void:
		network = p_network
		inputs = p_inputs
		for i in 2:
			sessions.append(RollbackSession.new(simulations[i], i, 1, func(packet: PackedByteArray) -> void:
				network.send(1 - i, packet, now)))

	## One tick on the devices in [param awake] (0, 1 or both).
	func run(awake: Array = [0, 1]) -> void:
		now += RollbackSession.FRAME_MS
		for i: int in awake:
			var session := sessions[i]
			for packet in network.take(i, now):
				session.receive(packet, int(now))
			var before := session.rollbacks
			var at: int = ticks[i]
			ticks[i] += 1
			if not session.tick(inputs[i][at % inputs[i].size()], int(now)):
				waits[i] += 1
			if session.rollbacks > before:
				replayed[i] += session.last_rollback
				longest[i] = maxi(longest[i], session.last_rollback)

	## Whether both devices have the same fight, on the newest frame final on both.
	func agree() -> bool:
		var at := mini(sessions[0].confirmed_frame(), sessions[1].confirmed_frame())
		return sessions[0].snapshot(at) == sessions[1].snapshot(at)


## Two [OnlineSession]s on this machine, connected by real WebRTC in real time.
class SessionPair extends RefCounted:
	var tree: SceneTree
	var broker := TinyBroker.new()
	var sessions: Array[OnlineSession] = []
	## Per device: rounds started and why matches ended.
	var rounds := [0, 0]
	var ends: Array[String] = ["-", "-"]
	var interruptions: Array[Array] = [[], []]

	func _init(p_tree: SceneTree, make_simulation: Callable) -> void:
		tree = p_tree
		NetConfig.test_broker = broker.url
		for i in 2:
			var session := OnlineSession.new()
			session.start_round = func(_characters: Array[int], _local: int) -> FightSimulation:
				rounds[i] += 1
				return make_simulation.call(i)
			session.ended.connect(func(reason: String) -> void: ends[i] = reason)
			session.interrupted.connect(func(reason: String) -> void: interruptions[i].append(reason))
			sessions.append(session)
			tree.root.add_child(session)

	## Runs both at 60 ticks per second until [param done] returns true. Returns
	## whether it did within [param seconds]. Devices in [param asleep] stand still.
	func run_until(done: Callable, seconds: float, asleep: Array = []) -> bool:
		for i in 2:
			sessions[i].set_physics_process(not asleep.has(i))
		var until := Time.get_ticks_msec() + int(seconds * 1000.0)
		while Time.get_ticks_msec() < until:
			var next := Time.get_ticks_usec() + 16667
			broker.poll()
			await tree.physics_frame
			for i in 2:
				if sessions[i].rollback and not asleep.has(i):
					var input := InputFrame.new()
					input.stick = Vector2(sin(sessions[i].rollback.frame * 0.05 + i), 0.0)
					sessions[i].rollback.tick(InputCodec.pack(input), Time.get_ticks_msec())
			if done.call():
				return true
			OS.delay_usec(maxi(next - Time.get_ticks_usec(), 0))
		return false

	func both(status: OnlineSession.Status) -> bool:
		return sessions[0].status == status and sessions[1].status == status

	func frames() -> int:
		return mini(sessions[0].rollback.confirmed_frame(), sessions[1].rollback.confirmed_frame()) \
				if sessions[0].rollback and sessions[1].rollback else -1

	func close() -> void:
		for session in sessions:
			session.leave()
			session.start_round = Callable()
			session.queue_free()
		broker.stop()
		NetConfig.test_broker = ""


func _initialize() -> void:
	_run.call_deferred()


## Which share of the tests to run, as (index from 1, count): [code]-- --shard=2/4[/code]
## runs every fourth test, starting with the second. All of them by default.
func _shard() -> Vector2i:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shard="):
			var parts := arg.trim_prefix("--shard=").split("/")
			var count := maxi(parts[1].to_int(), 1) if parts.size() == 2 else 1
			return Vector2i(clampi(parts[0].to_int(), 1, count), count)
	return Vector2i(1, 1)


## The words of [code]--only=a,b[/code]; empty runs every test.
func _only() -> PackedStringArray:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			return arg.trim_prefix("--only=").split(",", false)
	return []


func _run() -> void:
	var tests: Array[Callable] = [
		_test_formulas,
		_test_stale_queue,
		_test_input_tracker,
		_test_stick_thresholds,
		_test_stick_sources,
		_test_roster,
		_test_journey,
		_test_font_has_every_character,
		_test_short_hop_airtime,
		_test_soft_platforms,
		_test_ledge_grab,
		_test_knockback_and_weight,
		_test_grounded_slide,
		_test_tumble_landings,
		_test_move_reach,
		_test_shield,
		_test_grab_beats_shield,
		_test_grab_inputs,
		_test_grab_priority,
		_test_throws,
		_test_mash_out,
		_test_grab_interrupted,
		_test_projectiles,
		_test_projectiles_meet_attacks,
		_test_supply_and_refill,
		_test_special_hitboxes,
		_test_special_trap,
		_test_special_armor_and_throw,
		_test_special_carry,
		_test_special_creep,
		_test_special_parts,
		_test_special_quake_and_boost,
		_test_special_poison,
		_test_special_decoy,
		_test_special_stun_and_let_go,
		_test_special_counter,
		_test_special_loop,
		_test_special_nap,
		_test_special_conditions,
		_test_special_projectiles,
		_test_boomerang,
		_test_special_motions,
		_test_aimed_motion,
		_test_ko_and_respawn,
		_test_reaction_data,
		_test_reactions_change_nothing,
		_test_reactions_once,
		_test_fight_sounds,
		_test_sound_files,
		_test_volume_settings,
		_test_contact_point,
		_test_arrival,
		_test_top_knockouts,
		_test_water_splashes,
		_test_angkor_broken_gate,
		_test_angkor_counterweight_visits,
		_test_angkor_counterweight_riders,
		_test_stage_list,
		_test_boa,
		_test_amazon_root_loop,
		_test_amazon_towline,
		_test_stage_hazards,
		_test_stage_pieces,
		_test_himalaya_high_pass,
		_test_himalaya_claim_the_crack,
		_test_himalaya_falling_switchback,
		_test_stage_seams,
		_test_yellowstone_mineral_bowl,
		_test_yellowstone_aftersteam,
		_test_ice_and_wind,
		_test_predict_wind_and_ice,
		_test_arctic_snow_brakes,
		_test_arctic_ice_jack,
		_test_arctic_floe_ferries,
		_test_cpu_crosses_gaps,
		_test_outback_routes,
		_test_tokyo_crane,
		_test_fenway_batting,
		_test_fenway_high_hit,
		_test_fenway_snacks,
		_test_dummy,
		_test_random_inputs,
		_test_input_codec,
		_test_rollback_restores_everything,
		_test_rollback_through_a_match,
		_test_stage_hazard_rollback,
		_test_match_countdown,
		_test_match_stocks,
		_test_match_clock,
		_test_match_totals,
		_test_online_connections,
		_test_online_interruptions,
		_test_online_repairs_desync,
		_test_connection_codes,
		_test_room_codes,
		_test_game_fingerprint,
		_test_online_session,
		_test_cpu_perception_delay,
		_test_cpu_walks_toward_opponent,
		_test_cpu_macros,
		_test_move_profiles,
		_test_predict_trajectory,
		_test_predict_ground_contact,
		_test_hit_query_agreement,
		_test_cpu_determinism_and_inputs,
		_test_cpu_reaction,
		_test_cpu_punish,
		_test_cpu_no_self_destructs,
		_test_cpu_recovery_grid,
		_test_recovery_fidelity,
		_test_cpu_di,
		_test_cpu_grabs_shields,
		_test_cpu_mash_out,
		_test_cpu_answers_grabs,
		_test_cpu_leaves_hazard,
		_test_cpu_recovers_everywhere,
		_test_cpu_shots,
		_test_serengeti_fork,
		_test_serengeti_herd_pocket,
		_test_serengeti_herd_replay,
	]
	var only := _only()
	if not only.is_empty():
		tests = tests.filter(func(test: Callable) -> bool:
			for word in only:
				if word in String(test.get_method()):
					return true
			return false)
	var shard := _shard()
	for i in tests.size():
		if i % shard.y == shard.x - 1:
			@warning_ignore("redundant_await")
			await tests[i].call()

	print("\n%d checks, %d failed" % [_checks, _failures.size()])
	for failure in _failures:
		print("  FAIL: ", failure)
	quit(1 if _failures.size() > 0 else 0)


#region Helpers

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _near(actual: float, expected: float, tolerance: float, message: String) -> void:
	_check(absf(actual - expected) <= tolerance, "%s: expected %.3f ± %.3f, got %.3f" % [message, expected, tolerance, actual])


func _world(stage_scene: PackedScene = STAGE) -> TestWorld:
	var world := TestWorld.new()
	root.add_child(world)
	world.stage = stage_scene.instantiate() as Stage
	world.add_child(world.stage)
	world.ai_world = AiWorld.new(world.stage, world.fighters)
	return world


func _add_fighter(world: TestWorld, data: FighterData, position: Vector3, fn: Callable) -> Fighter:
	var fighter := FIGHTER.instantiate() as Fighter
	fighter.data = data
	fighter.stage = world.stage
	fighter.player_slot = world.fighters.size() + 1
	world.add_child(fighter)
	fighter.spawn(position)
	fighter.controller = ScriptedController.new(fn)
	world.fighters.append(fighter)
	return fighter


## Adds a CPU-controlled fighter.
func _add_cpu(world: TestWorld, data: FighterData, position: Vector3, level: int,
		mode: CpuController.Mode = CpuController.Mode.FIGHT, seed: int = 1) -> CpuController:
	var fighter := _add_fighter(world, data, position, func(_f: int) -> InputFrame: return null)
	var cpu := CpuController.new(level, mode)
	cpu.setup(world.ai_world, seed, data.cpu_profile)
	fighter.controller = cpu
	return cpu


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _input(stick := Vector2.ZERO) -> InputFrame:
	var input := InputFrame.new()
	input.stick = stick
	input.tap_jump = false
	return input


func _feet_units(fighter: Fighter) -> float:
	return Units.to_units(fighter.global_position.y)


## Every character in fighters/roster/ (<name>/<name>.tres).
func _load_roster() -> Array[FighterData]:
	var roster: Array[FighterData] = []
	for dir in DirAccess.get_directories_at(ROSTER_DIR):
		var path := ROSTER_DIR + "%s/%s.tres" % [dir, dir]
		if ResourceLoader.exists(path):
			roster.append(load(path) as FighterData)
	return roster

#endregion


func _test_formulas() -> void:
	# Knockback formula by hand: 12% hit, 50% after, weight 100, BKB 30, KBG 100.
	var expected := ((5.0 + 50.0 * 12.0 / 20.0) * (200.0 / 200.0) * 1.4 + 18.0) * 1.0 + 30.0
	_near(SmashFormulas.knockback(50.0, 12.0, 100.0, 100.0, 30.0), expected, 0.001, "knockback formula")
	# Heavier targets take less knockback.
	_check(SmashFormulas.knockback(80.0, 15.0, 130.0, 100.0, 20.0) < SmashFormulas.knockback(80.0, 15.0, 98.0, 100.0, 20.0),
			"heavier fighters take less knockback")
	# Set knockback ignores percent.
	_near(SmashFormulas.knockback(0.0, 5.0, 100.0, 100.0, 0.0, 10.0),
			SmashFormulas.knockback(150.0, 30.0, 100.0, 100.0, 0.0, 10.0), 0.001, "set knockback ignores percent and damage")
	_check(SmashFormulas.hitstun_frames(100.0) == 39, "hitstun at 100 knockback is 39 frames")
	_check(SmashFormulas.is_tumble(80.0) and not SmashFormulas.is_tumble(79.9), "tumble threshold is 80")
	_check(SmashFormulas.hitlag_frames(10.0) == 12, "hitlag for 10 damage is floor(10*0.65+6) = 12")
	_check(SmashFormulas.hitlag_frames(100.0) == SmashFormulas.MAX_HITLAG, "hitlag is capped at 30")
	_near(SmashFormulas.sakurai_angle(50.0, true), 0.0, 0.001, "Sakurai angle grounded, low knockback")
	_near(SmashFormulas.sakurai_angle(100.0, true), 38.0, 0.001, "Sakurai angle grounded, high knockback")
	_near(SmashFormulas.sakurai_angle(74.0, true), 19.0, 0.001, "Sakurai angle lerps between 60 and 88")
	_near(SmashFormulas.sakurai_angle(10.0, false), 38.0, 0.001, "Sakurai angle aerial")
	_near(SmashFormulas.apply_di(0.0, Vector2(0.0, 1.0)), SmashFormulas.DI_MAX_ANGLE, 0.0001, "full perpendicular DI")
	_near(SmashFormulas.apply_di(0.0, Vector2.RIGHT), 0.0, 0.0001, "parallel DI does nothing")
	_near(SmashFormulas.launch_speed_influence(deg_to_rad(90.0), Vector2(0.0, 1.0)), 1.0, 0.0001, "no LSI on vertical launches")
	_near(SmashFormulas.launch_speed_influence(deg_to_rad(40.0), Vector2(0.0, 1.0)), SmashFormulas.LSI_UP, 0.0001, "LSI up")
	_near(SmashFormulas.rage(150.0), 1.1, 0.0001, "max rage")
	_near(SmashFormulas.shield_scale(SmashFormulas.SHIELD_MAX), 1.0, 0.0001, "full shield scale")


func _test_stale_queue() -> void:
	var queue := StaleMoveQueue.new()
	_near(queue.multiplier(&"jab"), SmashFormulas.FRESHNESS_BONUS, 0.0001, "fresh move bonus")
	queue.push(&"jab")
	_near(queue.multiplier(&"jab"), 1.0 - 0.09, 0.0001, "once stale")
	queue.push(&"jab")
	_near(queue.multiplier(&"jab"), 1.0 - 0.09 - 0.08545, 0.0001, "twice stale")
	for i in 9:
		queue.push(&"ftilt")
	_near(queue.multiplier(&"jab"), SmashFormulas.FRESHNESS_BONUS, 0.0001, "queue holds 9 moves")


func _test_input_tracker() -> void:
	var tracker := InputTracker.new()
	tracker.feed(_input())
	tracker.feed(_input(Vector2(1.0, 0.0)))
	_check(tracker.flicked_x() == 1, "instant full tilt is a flick")
	tracker.feed(_input(Vector2(1.0, 0.0)))
	_check(tracker.flicked_x() == 0, "a held flick only registers once")

	var slow := InputTracker.new()
	for x: float in [0.0, 0.2, 0.4, 0.55, 0.7, 0.85, 1.0]:
		slow.feed(_input(Vector2(x, 0.0)))
		_check(slow.flicked_x() == 0, "slow tilt to %.2f is not a flick" % x)

	var buffered := InputTracker.new()
	var press := _input()
	press.attack = true
	buffered.feed(press)
	for i in InputTracker.BUFFER_FRAMES:
		buffered.feed(_input())
	_check(buffered.buffered(InputTracker.Btn.ATTACK), "press is buffered for 9 frames")
	buffered.feed(_input())
	_check(not buffered.buffered(InputTracker.Btn.ATTACK), "press expires after the buffer window")


## Feeds [param values] as raw horizontal stick deflections, one per frame, and
## returns the tracker.
func _feed_stick(values: Array[float]) -> InputTracker:
	var tracker := InputTracker.new()
	for x in values:
		tracker.feed(_input(Vector2(x, 0.0)))
	return tracker


## Thresholds are physical deflections: nothing is rescaled on the way.
func _test_stick_thresholds() -> void:
	_check(_feed_stick([0.19]).current.stick == Vector2.ZERO, "a stick at 0.19 reads as centered")
	_near(_feed_stick([0.21]).current.stick.x, 0.21, 0.0001, "a stick at 0.21 walks, and isn't rescaled")
	_check(_feed_stick([0.0, 0.81]).flicked_x() == 1, "a one-frame flick to 0.81 registers")
	_check(_feed_stick([0.0, 0.4, 0.81]).flicked_x() == 1, "a two-frame flick to 0.81 registers")
	_check(_feed_stick([0.0, 0.3, 0.6, 0.81]).flicked_x() == 1, "a three-frame flick to 0.81 registers")
	_check(_feed_stick([0.0, 0.79]).flicked_x() == 0, "0.79 is a tilt, not a flick")
	_check(_feed_stick([0.35, 0.35, 0.35, 0.35, 0.9]).flicked_x() == 0, "a flick has to start near neutral")
	for tilt: Array in [[0.81, true], [0.79, false]]:
		var tracker := _feed_stick([0.0])
		var press := _input(Vector2(tilt[0], 0.0))
		press.attack = true
		tracker.feed(press)
		_check(tracker.attack_is_smash == tilt[1], "stick to %.2f + attack is a %s" % [tilt[0], "smash" if tilt[1] else "tilt"])


## The gamepad and touch sticks both deliver the raw deflection to the tracker.
## (PlayerController can't be loaded here: it needs the GameInput autoload.)
func _test_stick_sources() -> void:
	var actions := PlayerActions.new(1)
	for deflection: float in [0.1, 0.21, 0.5, 0.81, 1.0]:
		var motion := InputEventJoypadMotion.new()
		motion.device = 0
		motion.axis = JOY_AXIS_LEFT_X
		motion.axis_value = deflection
		Input.parse_input_event(motion)
		Input.flush_buffered_events()
		_near(actions.read_stick().x, deflection, 0.001, "gamepad stick at %.2f" % deflection)
	var center := InputEventJoypadMotion.new()
	center.device = 0
	center.axis = JOY_AXIS_LEFT_X
	Input.parse_input_event(center)
	Input.flush_buffered_events()

	var touch_stick := TouchStick.new()
	root.add_child(touch_stick)
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = Vector2(200.0, 200.0)
	touch_stick._gui_input(touch)
	for deflection: float in [0.1, 0.21, 0.5, 0.81, 1.0]:
		var drag := InputEventScreenDrag.new()
		drag.position = touch.position + Vector2(0.0, -deflection * touch_stick.radius)
		touch_stick._gui_input(drag)
		_near(actions.read_stick().y, deflection, 0.001, "touch stick at %.2f" % deflection)
	touch_stick.free()
	_check(actions.read_stick() == Vector2.ZERO, "removing the touch stick releases it")


## Every character in fighters/roster/ (<name>/<name>.tres): complete model, and
## stats that produce their motion. (match.tscn can't be loaded here: it needs
## the GameInput autoload, which --script runs don't load.)
func _test_roster() -> void:
	var match_text := FileAccess.get_file_as_string("res://match/match.tscn")
	var roster := _load_roster()
	for data in roster:
		_check(match_text.contains('path="%s"' % data.resource_path), "%s is selectable (listed in match.tscn)" % data.display_name)
		_check(data.species != "" and data.description != "", "%s says what animal it is and how it plays" % data.display_name)
		_test_grab_data(data)
	_check(roster.size() >= 2, "found %d roster characters" % roster.size())
	var guests: Array[String] = []
	for data in roster:
		if data.is_guest():
			guests.append(data.display_name)
	guests.sort()
	_check(guests == (["Gnocci", "HussHussHuss", "Sammy", "Toast"] as Array[String]), "only the guests have names of their own (%s)" % ", ".join(guests))
	_test_ratings(roster)
	for data in roster:
		_test_model(data)
		await _test_move_visuals(data)
		await _test_model_spins_in_place(data)
		await _test_jump_heights(data)
		await _test_ground_speeds(data)
		await _test_fall_speeds(data)


## The bars in the menus: for everything somebody is the best and somebody the
## worst, and they follow the stats.
func _test_ratings(roster: Array[FighterData]) -> void:
	var ratings := FighterRating.of_all(roster)
	for i in FighterRating.TITLES.size():
		var values := ratings.map(func(rating: PackedFloat32Array) -> float: return rating[i])
		_check(values.min() >= 0.0 and values.max() <= 1.0 and values.max() - values.min() > 0.75, "%s tells the animals apart (%.2f to %.2f)" % [FighterRating.TITLES[i], values.min(), values.max()])
	for i in roster.size():
		_check(roster.any(func(data: FighterData) -> bool: return data.stats.weight > roster[i].stats.weight) or ratings[i][2] == 1.0, "the heaviest has a full bar")


func _test_model(data: FighterData) -> void:
	var model := data.model_scene.instantiate() if data.model_scene else null
	_check(model is FighterModel, "%s has a FighterModel scene" % data.display_name)
	if model is KeyframedFighterModel:
		_test_keyframed_clips(model as KeyframedFighterModel, data)
	if model:
		model.free()


## A clip for every state, and one for every move, exactly as long as the move:
## that's what lines the picture up with the hitboxes.
func _test_keyframed_clips(model: KeyframedFighterModel, data: FighterData) -> void:
	var player := model.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	_check(player != null, "%s model has an AnimationPlayer" % data.display_name)
	if not player:
		return
	for clip in KeyframedFighterModel.STATE_CLIPS:
		_check(player.has_animation(clip), "%s has the clip %s" % [data.display_name, clip])
	for property in data.moveset.get_property_list():
		var value: Variant = data.moveset.get(property.name)
		if not value is MoveData:
			continue
		var move := value as MoveData
		_check(player.has_animation(property.name), "%s has a clip for %s" % [data.display_name, property.name])
		if player.has_animation(property.name):
			_near(player.get_animation(property.name).length * 60.0, move.total_frames, 1.01,
					"%s %s: clip length in frames" % [data.display_name, property.name])


## Desktops borrow missing characters from the system's fonts, browsers can't:
## whatever a script or scene writes has to be in the built-in font.
func _test_font_has_every_character() -> void:
	var font := ThemeDB.fallback_font
	var folders: Array[String] = ["res://ui", "res://match", "res://fighters", "res://stages", "res://net", "res://combat"]
	var files := 0
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for child in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(child))
		for file in DirAccess.get_files_at(folder):
			if not file.get_extension() in ["gd", "tscn", "tres"]:
				continue
			files += 1
			var missing := ""
			for line in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
				if line.strip_edges().begins_with("#"):
					continue
				for i in line.length():
					var code := line.unicode_at(i)
					if code > 126 and not font.has_char(code):
						missing += line[i]
			_check(missing.is_empty(), "%s: the font has every character (not %s)" % [file, missing])
	_check(files > 50, "looked through the scripts and scenes (%d)" % files)


## Props and effects: on their move's frames and no others, and never beside the
## body they stand in for.
func _test_move_visuals(data: FighterData) -> void:
	var slots: Dictionary[StringName, bool] = {}
	var world := _world()
	var fighter := _add_fighter(world, data, Vector3.ZERO, func(_f: int) -> InputFrame: return _input())
	for child in fighter.model.get_children():
		var visual := child as MoveVisual
		if not visual:
			continue
		var name := "%s's %s" % [data.display_name, visual.name]
		var move := data.moveset.get_move(visual.slot)
		_check(move != null, "%s belongs to a move (%s)" % [name, visual.slot])
		if move:
			slots[visual.slot] = true
			_check(visual.first_frame >= 1 and visual.first_frame <= visual.last_frame and visual.last_frame <= move.total_frames,
					"%s is there during the move (%d-%d of %d)" % [name, visual.first_frame, visual.last_frame, move.total_frames])
		var rows := visual.path.size() / float(MoveVisual.VALUES)
		_check(rows == 1.0 or rows == visual.last_frame - visual.first_frame + 1, "%s has a place for every frame (%.1f)" % [name, rows])
	for slot in slots:
		for facing: int in [1, -1]:
			fighter.spawn(Vector3.ZERO)
			fighter.facing = facing
			fighter.start_attack(slot, data.moveset.get_move(slot))
			var wrong := 0
			while fighter.current_attack():
				fighter.sync_visuals()
				var replaced := false
				for child in fighter.model.get_children():
					var visual := child as MoveVisual
					if visual:
						var frame := fighter.current_attack().frame
						var due := visual.slot == slot and frame >= visual.first_frame and frame <= visual.last_frame
						wrong += int(visual.visible != due or not visual.global_transform.is_finite())
						replaced = replaced or (due and visual.replaces_body)
					var vine := child as VineVisual
					if vine and vine.visible and fighter.current_attack().frame <= vine.let_go_frame:
						# In the hand, or between the two while they pass each other.
						var model := fighter.model as KeyframedFighterModel
						var grip := Geometry3D.get_closest_point_to_segment(vine.global_position,
								model.bone_point(vine.hands[0], vine.palm), model.bone_point(vine.hands[-1], vine.palm))
						wrong += int(vine.global_position.distance_to(grip) > 0.01)
				wrong += int((fighter.model.get_node("Pivot") as Node3D).visible == replaced)
				await _frames(1)
			fighter.sync_visuals()
			for child in fighter.model.get_children():
				wrong += int(child is MoveVisual and (child as MoveVisual).visible)
			_check(wrong == 0, "%s %s facing %d shows the right things on the right frames (%d wrong)" % [data.display_name, slot, facing, wrong])
	world.free()


## A tumbling body, and one that turns toward its aimed dash, turns about its
## middle: the picture stays on the hurtbox, whichever way it faces.
func _test_model_spins_in_place(data: FighterData) -> void:
	var world := _world()
	var fighter := _add_fighter(world, data, Vector3(0.0, 20.0, 0.0), func(_f: int) -> InputFrame: return _input())
	var pivot := fighter.model.get_node("Pivot") as Node3D
	var middle := Vector3(0.0, Units.to_meters(data.stats.height) * 0.5, 0.0)
	var special := data.moveset.up_special
	for facing: int in [1, -1]:
		var worst := 0.0
		for flight: String in KeyframedFighterModel.Flight:
			var turned := 0.0
			fighter.spawn(Vector3(0.0, 20.0, 0.0))
			fighter.facing = facing
			fighter.sync_visuals()
			var upright := pivot.basis.get_rotation_quaternion()
			fighter.velocity_knockback = Vector2(facing * -2.0, 1.0)
			# The frame decides how it flies.
			fighter.frame_count = 400 + KeyframedFighterModel.Flight[flight]
			fighter.change_state(HitstunState.new(fighter, 40, true))
			worst = 0.0
			for i in 40:
				await _frames(1)
				fighter.sync_visuals()
				worst = maxf(worst, (pivot.transform * middle).distance_to(middle))
				_check(i > 0 or (fighter.model as KeyframedFighterModel)._flight == KeyframedFighterModel.Flight[flight], "%s takes off as %s" % [data.display_name, flight])
				turned = maxf(turned, upright.angle_to(pivot.basis.get_rotation_quaternion()))
			var enough := turned < 2.0 if flight == "RUNNING" else turned > 2.0
			_check(enough and worst < 0.01, "%s in a %s stays in place facing %d (turned %.1f, off by %.2f m)" % [data.display_name, flight, facing, turned, worst])
		if special and special.motion_aim_speed > 0.0:
			fighter.spawn(Vector3(0.0, 20.0, 0.0))
			fighter.facing = facing
			fighter.start_attack(&"up_special", special)
			worst = 0.0
			for i in special.motion_end:
				await _frames(1)
				fighter.sync_visuals()
				worst = maxf(worst, (pivot.transform * middle).distance_to(middle))
			_check(worst < 0.01, "%s dashes in place facing %d (off by %.2f m)" % [data.display_name, facing, worst])
	world.free()


func _test_jump_heights(data: FighterData) -> void:
	var stats := data.stats
	var name := data.display_name
	# Full hop: hold jump through jumpsquat.
	var world := _world()
	var fighter := _add_fighter(world, data, Vector3.ZERO, func(f: int) -> InputFrame:
		var input := _input()
		input.jump = f >= 5 and f < 20
		return input)
	await _frames(4)
	var ground := _feet_units(fighter)
	var peak := ground
	for i in 120:
		await physics_frame
		peak = maxf(peak, _feet_units(fighter))
	_near(peak - ground, stats.full_hop_height, 1.0, "%s full hop height" % name)
	world.free()

	# Short hop: release jump before jumpsquat ends.
	world = _world()
	fighter = _add_fighter(world, data, Vector3.ZERO, func(f: int) -> InputFrame:
		var input := _input()
		input.jump = f == 5
		return input)
	await _frames(4)
	ground = _feet_units(fighter)
	peak = ground
	for i in 90:
		await physics_frame
		peak = maxf(peak, _feet_units(fighter))
	_near(peak - ground, stats.short_hop_height, 1.0, "%s short hop height" % name)
	world.free()

	# Double jump at the apex of a full hop.
	world = _world()
	var apex := [0]
	fighter = _add_fighter(world, data, Vector3.ZERO, func(f: int) -> InputFrame:
		var input := _input()
		input.jump = (f >= 5 and f < 12) or (apex[0] > 0 and f >= apex[0] and f < apex[0] + 3)
		return input)
	await _frames(12)
	while fighter.velocity_self.y > 0.0:
		await physics_frame
	var before := _feet_units(fighter)
	apex[0] = (fighter.controller as ScriptedController).frame + 1
	peak = before
	var used_both := false
	for i in 120:
		await physics_frame
		peak = maxf(peak, _feet_units(fighter))
		used_both = used_both or fighter.jumps_used == 2
	_near(peak - before, stats.air_jump_height, 1.5, "%s double jump height" % name)
	_check(used_both, "%s used both jumps" % name)
	world.free()


func _test_short_hop_airtime() -> void:
	# ultimateframedata lists Mario's short hop at 40 frames; Cat uses Mario's stats.
	var world := _world()
	var fighter := _add_fighter(world, CAT, Vector3.ZERO, func(f: int) -> InputFrame:
		var input := _input()
		input.jump = f == 5
		return input)
	await _frames(4)
	var airborne := 0
	for i in 90:
		await physics_frame
		if not fighter.grounded:
			airborne += 1
		elif airborne > 0:
			break
	_near(airborne, 40.0, 2.0, "Cat short hop airtime (Mario: 40 frames)")
	world.free()

	# Full hops run longer than Ultimate's listed 56 frames (see docs/physics.md); report it.
	world = _world()
	fighter = _add_fighter(world, CAT, Vector3.ZERO, func(f: int) -> InputFrame:
		var input := _input()
		input.jump = f >= 5 and f < 20
		return input)
	await _frames(4)
	airborne = 0
	for i in 120:
		await physics_frame
		if not fighter.grounded:
			airborne += 1
		elif airborne > 0:
			break
	print("Cat full hop airtime: %d frames (Ultimate Mario: 56)" % airborne)
	world.free()


func _test_ground_speeds(data: FighterData) -> void:
	var stats := data.stats
	var name := data.display_name
	# Walk: tilt slowly to 0.75 so it isn't a flick.
	var world := _world()
	var fighter := _add_fighter(world, data, Vector3(-6.0, 0.0, 0.0), func(f: int) -> InputFrame:
		return _input(Vector2(minf(f * 0.1, 0.75), 0.0)))
	await _frames(40)
	_check(fighter.state is WalkState, "%s is walking after a slow tilt (%s)" % [name, fighter.state.state_name()])
	_near(fighter.velocity_self.x, stats.walk_speed * 0.75, 0.01, "%s walk speed at 0.75 tilt" % name)
	world.free()

	# Dash then run: flick to full tilt.
	world = _world()
	fighter = _add_fighter(world, data, Vector3(-7.0, 0.0, 0.0), func(f: int) -> InputFrame:
		return _input(Vector2(1.0 if f >= 3 else 0.0, 0.0)))
	await _frames(3)
	_check(fighter.state is DashState, "%s dashes on a flick" % name)
	_near(fighter.velocity_self.x, stats.initial_dash_speed, 0.001, "%s initial dash speed" % name)
	await _frames(stats.dash_frames + 30)
	_check(fighter.state is RunState, "%s runs after the dash (%s)" % [name, fighter.state.state_name()])
	_near(fighter.velocity_self.x, stats.run_speed, 0.001, "%s run speed" % name)
	world.free()


func _test_fall_speeds(data: FighterData) -> void:
	var stats := data.stats
	var world := _world()
	var fighter := _add_fighter(world, data, Vector3(0.0, 12.0, 0.0), func(f: int) -> InputFrame:
		return _input(Vector2(0.0, -1.0 if f >= 40 else 0.0)))
	await _frames(35)
	_near(fighter.velocity_self.y, -stats.fall_speed, 0.001, "%s terminal fall speed" % data.display_name)
	await _frames(6)
	_check(fighter.fast_falling, "%s fast falls on a down tap" % data.display_name)
	_near(fighter.velocity_self.y, -stats.fast_fall_speed(), 0.001, "%s fast fall speed" % data.display_name)
	world.free()


func _test_soft_platforms() -> void:
	var world := _world()
	var drop := [0]
	var fighter := _add_fighter(world, CAT, Vector3(-3.75, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.jump = f >= 5 and f < 15
		if drop[0] > 0 and f >= drop[0]:
			input.stick = Vector2(0.0, -1.0)
		return input)
	await _frames(100)
	var platform_top := world.stage.soft_platforms[0].get_top()
	_check(fighter.grounded, "Cat landed after jumping through the platform")
	_near(fighter.global_position.y, platform_top, 0.06, "Cat stands on the soft platform")
	drop[0] = (fighter.controller as ScriptedController).frame + 1
	await _frames(60)
	_check(fighter.grounded and fighter.global_position.y < 0.1, "Cat dropped through to the main platform (y %.2f)" % fighter.global_position.y)
	world.free()


func _test_ledge_grab() -> void:
	var world := _world()
	var climb := [0]
	var fighter := _add_fighter(world, CAT, Vector3(8.7, -0.9, 0.0), func(f: int) -> InputFrame:
		return _input(Vector2(-1.0 if climb[0] > 0 and f >= climb[0] else 0.0, 0.0)))
	await _frames(10)
	_check(fighter.state is LedgeHangState, "Cat grabs the ledge (%s)" % fighter.state.state_name())
	_check(fighter.is_intangible(), "ledge grab grants intangibility")
	climb[0] = (fighter.controller as ScriptedController).frame + 1
	await _frames(CAT.stats.ledge_getup_frames + LedgeHangState.GRAB_LAG + 10)
	_check(fighter.grounded and fighter.global_position.x < 8.0, "Cat climbs onto the stage (x %.2f)" % fighter.global_position.x)
	world.free()


## Cat forward smashes a target at 100%; compares the launch with the formulas
## and checks that the heavier Bear flies less far.
func _hit_with_forward_smash(target: FighterData, percent: float) -> Dictionary:
	var world := _world()
	var attacker := _add_fighter(world, CAT, Vector3(-0.5, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.smash = f == 5
		return input)
	var victim := _add_fighter(world, target, Vector3(0.45, 0.0, 0.0), func(_f: int) -> InputFrame:
		return _input())
	attacker.facing = 1
	victim.facing = -1
	await _frames(2)
	victim.percent = percent
	var hit_frame := -1
	for i in 40:
		await physics_frame
		if victim.last_hit:
			hit_frame = i
			break
	var info := victim.last_hit
	var result := {"hit": info != null}
	if info:
		await _frames(info.hitlag + 1)
		var start_x := victim.global_position.x
		await _frames(60)
		result["info"] = info
		result["distance"] = victim.global_position.x - start_x
		result["move"] = CAT.moveset.forward_smash
	world.free()
	return result


func _test_knockback_and_weight() -> void:
	var on_cat := await _hit_with_forward_smash(CAT, 100.0)
	var on_bear := await _hit_with_forward_smash(BEAR, 100.0)
	_check(on_cat["hit"] and on_bear["hit"], "forward smash connects")
	if not (on_cat["hit"] and on_bear["hit"]):
		return
	var info: HitInfo = on_cat["info"]
	var hitbox: HitboxData = (on_cat["move"] as MoveData).hitboxes[0]
	var fresh := SmashFormulas.FRESHNESS_BONUS
	var expected_damage := hitbox.damage * fresh * SmashFormulas.ONE_ON_ONE_DAMAGE
	_near(info.damage, expected_damage, 0.01, "forward smash damage (fresh, 1v1)")
	var expected_kb := SmashFormulas.knockback(100.0 + expected_damage,
			hitbox.damage * (1.0 + (fresh - 1.0) * SmashFormulas.STALENESS_KNOCKBACK_SHARE),
			CAT.stats.weight, hitbox.knockback_growth, hitbox.base_knockback)
	_near(info.knockback, expected_kb, 0.01, "knockback matches the formula")
	_check(info.hitstun == SmashFormulas.hitstun_frames(info.knockback), "hitstun matches the formula")
	_near(info.launch_speed, info.knockback * SmashFormulas.LAUNCH_SPEED_PER_KNOCKBACK, 0.01, "launch speed is 0.03 × knockback")
	_near(info.angle, SmashFormulas.SAKURAI_HIGH_ANGLE, 0.01, "Sakurai angle at high knockback")
	_check(info.tumble, "a 100% forward smash tumbles")
	var bear_info: HitInfo = on_bear["info"]
	_check(bear_info.knockback < info.knockback, "Bear (weight %.0f) takes less knockback than Cat (%.0f)" % [BEAR.stats.weight, CAT.stats.weight])
	_check(on_bear["distance"] < on_cat["distance"], "Bear travels less far (%.2f m vs %.2f m)" % [on_bear["distance"], on_cat["distance"]])


## Launches a standing [param data] along the ground at [param speed] for
## [param hitstun] frames. Returns how far it slid until it could act, and its
## knockback velocity on that frame.
func _ground_slide(data: FighterData, speed: float, hitstun: int) -> Dictionary:
	var world := _world()
	var fighter := _add_fighter(world, data, Vector3(-4.0, 0.0, 0.0), func(_f: int) -> InputFrame: return _input())
	await _frames(2)
	var start_x := fighter.global_position.x
	fighter.change_state(HitstunState.new(fighter, hitstun, false))
	fighter.velocity_knockback = Vector2(speed, 0.0)
	for i in hitstun + 5:
		await physics_frame
		if not fighter.state is HitstunState:
			break
	var result := {"distance": Units.to_units(fighter.global_position.x - start_x),
			"left": fighter.velocity_knockback, "state": fighter.state.state_name()}
	world.free()
	return result


## Cat's forward tilt on a standing [param data] at 40%: the same results as
## [method _ground_slide], for a real hit.
func _forward_tilt_slide(data: FighterData) -> Dictionary:
	var world := _world()
	var attacker := _add_fighter(world, CAT, Vector3(-0.5, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input(Vector2(0.6 if f == 5 else 0.0, 0.0))
		input.attack = f == 5
		return input)
	var victim := _add_fighter(world, data, Vector3(0.45, 0.0, 0.0), func(_f: int) -> InputFrame: return _input())
	attacker.facing = 1
	await _frames(2)
	victim.percent = 40.0
	var start_x := victim.global_position.x
	var was_hit := false
	for i in 120:
		await physics_frame
		was_hit = was_hit or victim.state is HitstunState
		if was_hit and not victim.state is HitstunState:
			break
	var result := {"hit": was_hit, "distance": Units.to_units(victim.global_position.x - start_x),
			"left": victim.velocity_knockback, "state": victim.state.state_name()}
	world.free()
	return result


## Traction slows a grounded launch, and none of it is left once the fighter can act.
func _test_grounded_slide() -> void:
	var horse := await _ground_slide(HORSE, 1.5, 30)
	var bull := await _ground_slide(BULL, 1.5, 30)
	_check(horse["distance"] > bull["distance"] + 0.5, "Horse slides further than Bull from the same launch (%.1f vs %.1f)" % [horse["distance"], bull["distance"]])
	# Hitstun too short for the slide to stop by itself.
	var cut := await _ground_slide(HORSE, 2.0, 5)
	_check(cut["state"] == &"Idle" and cut["left"] == Vector2.ZERO, "no knockback on the first actionable frame (%s, %s)" % [cut["state"], cut["left"]])
	var slides := {}
	for data: FighterData in [HORSE, BULL]:
		var slide := await _forward_tilt_slide(data)
		_check(slide["hit"] and slide["state"] == &"Idle" and slide["left"] == Vector2.ZERO,
				"%s has no knockback on its first actionable frame after a forward tilt (%s, %s)" % [data.display_name, slide["state"], slide["left"]])
		slides[data] = slide["distance"]
	_check(slides[HORSE] > slides[BULL], "Horse slides further than Bull from a forward tilt (%.1f vs %.1f)" % [slides[HORSE], slides[BULL]])


## Drops a tumbling Cat onto the stage with [param knockback], one jump and the
## air dodge spent. [param shield_at]: frame of a shield press, 0 for none.
## Returns the fighter on its first ground contact; the caller frees the world.
func _tumble_contact(world: TestWorld, knockback: Vector2, shield_at: int = 0) -> Fighter:
	var fighter := _add_fighter(world, CAT, Vector3(-2.0, 1.0, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.shield = f == shield_at
		return input)
	fighter.change_state(HitstunState.new(fighter, 60, true))
	fighter.velocity_knockback = knockback
	fighter.jumps_used = 2
	fighter.air_dodge_used = true
	for i in 60:
		var falling := fighter.velocity_self.y
		await physics_frame
		# Landing (or bouncing) clears the falling speed.
		if fighter.grounded or falling < 0.0 and fighter.velocity_self.y == 0.0:
			break
	return fighter


## Only downward launch speed bounces, and a bounce restores nothing.
func _test_tumble_landings() -> void:
	var world := _world()
	var fighter := await _tumble_contact(world, Vector2(2.6, -0.45))
	_check(fighter.state is KnockdownState and fighter.grounded and fighter.velocity_knockback == Vector2.ZERO,
			"a shallow tumble landing knocks down (%s, %s)" % [fighter.state.state_name(), fighter.velocity_knockback])
	_check(fighter.jumps_used == 0 and not fighter.air_dodge_used, "a knockdown restores jumps and air dodge")
	world.free()

	world = _world()
	fighter = await _tumble_contact(world, Vector2(2.6, -0.45), 1)
	_check(fighter.state.state_name() == &"Tech", "a shallow tumble landing can be teched (%s)" % fighter.state.state_name())
	world.free()

	world = _world()
	fighter = await _tumble_contact(world, Vector2(0.5, -3.0))
	_check(fighter.state is HitstunState and not fighter.grounded and fighter.velocity_knockback.y > 1.0,
			"a steep tumble landing bounces (%s, %s)" % [fighter.state.state_name(), fighter.velocity_knockback])
	_check(fighter.jumps_used == 2 and fighter.air_dodge_used, "a bounce doesn't restore jumps or the air dodge (%d, %s)" % [fighter.jumps_used, fighter.air_dodge_used])
	for i in 90:
		await physics_frame
		if fighter.grounded:
			break
	_check(fighter.state is KnockdownState and fighter.jumps_used == 0, "the landing after a bounce knocks down (%s)" % fighter.state.state_name())
	world.free()


## Every grounded attack of every fighter hits every other fighter standing at
## resting distance (hurtboxes touching, where Match._separate_fighters leaves
## them), unless the move is flagged anti_air_only. Specials are exempt: some
## recover, some leap over people. At that distance and a bit closer and
## further, the CPU's reach data predicts the exact frame each move connects.
func _test_move_reach() -> void:
	var roster := _load_roster()
	var world := ReachWorld.new()
	var stage := STAGE.instantiate() as Stage
	world.add_child(stage)
	root.add_child(world)
	for attacker_data in roster:
		for victim_data in roster:
			world.attackers.append(_add_reach_fighter(world, stage, attacker_data))
			world.victims.append(_add_reach_fighter(world, stage, victim_data))
	world.hit_frames.resize(world.attackers.size())

	var slots := MoveBook.GROUND_SLOTS + ([Moveset.DASH_ATTACK, Moveset.DASH_GRAB] as Array[StringName])
	for spacing: float in [1.0, 0.7, 1.3]:
		for slot in slots:
			var frames := 0
			for i in world.attackers.size():
				var attacker := world.attackers[i]
				var victim := world.victims[i]
				var gap := (attacker.stats.half_width() + victim.stats.half_width()) * spacing
				attacker.spawn(Vector3.ZERO)
				victim.spawn(Vector3(Units.to_meters(gap), 0.0, 0.0))
				attacker.facing = 1
				victim.facing = -1
				victim.last_hit = null
				world.hit_frames[i] = -1
				var move := attacker.moveset.get_move(slot)
				if move:
					attacker.start_attack(slot, move)
					frames = maxi(frames, MoveBook.of(attacker.moveset).get_profile(slot).active_end)
			if frames == 0:
				continue
			await _frames(frames + 1)
			for i in world.attackers.size():
				var attacker := world.attackers[i]
				var move := attacker.moveset.get_move(slot)
				if move:
					_check_reach(attacker, world.victims[i], slot, move, spacing, world.hit_frames[i])
	world.free()


func _check_reach(attacker: Fighter, victim: Fighter, slot: StringName, move: MoveData, spacing: float, hit_frame: int) -> void:
	var label := "%s %s (%s) on standing %s at %.1f× resting distance" % [attacker.data.display_name, slot,
			move.display_name, victim.data.display_name, spacing]
	if spacing == 1.0 and not move.anti_air_only and not MoveProfile.SPECIAL_SLOTS.has(slot):
		_check(hit_frame > 0, "%s connects" % label)
	var gap := (attacker.stats.half_width() + victim.stats.half_width()) * spacing
	var profile := MoveBook.of(attacker.moveset).get_profile(slot)
	var target_path := PackedVector2Array()
	target_path.resize(profile.active_end + 1)
	target_path.fill(Vector2(gap, 0.0))
	var predicted := profile.first_contact(Vector2.ZERO, PackedVector2Array(), 1, 0, target_path,
			victim.stats.hurt_pill())
	_check(predicted == hit_frame, "%s: CPU reach data predicts frame %d, HitResolver hit on %d" % [label, predicted, hit_frame])
	_check(hit_frame < 0 or profile.max_extent >= gap - victim.stats.hurt_pill().x - victim.stats.hurt_pill().z,
			"%s: within the CPU's max_extent" % label)


## A fighter without its model (hundreds of them stand in for the roster).
func _add_reach_fighter(world: ReachWorld, stage: Stage, data: FighterData) -> Fighter:
	var fighter := FIGHTER.instantiate() as Fighter
	fighter.data = data.duplicate() as FighterData
	fighter.data.model_scene = null
	fighter.stage = stage
	world.add_child(fighter)
	return fighter


func _test_shield() -> void:
	var world := _world()
	var attacker := _add_fighter(world, BEAR, Vector3(-0.6, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.attack = f == 20
		return input)
	var defender := _add_fighter(world, CAT, Vector3(0.6, 0.0, 0.0), func(_f: int) -> InputFrame:
		var input := _input()
		input.shield = true
		return input)
	attacker.facing = 1
	defender.facing = -1
	await _frames(40)
	_check(defender.percent == 0.0, "shield blocks the damage")
	_check(defender.last_hit != null and defender.last_hit.shielded, "the hit registered on the shield")
	_check(defender.shield_hp < SmashFormulas.SHIELD_MAX - 5.0, "shield took damage (%.1f)" % defender.shield_hp)
	world.free()


#region Projectiles and special moves

static var _gadget_data: FighterData

## Cat with one of everything the special moves can do: jab throws something
## straight (two in the air at most), neutral air something that falls, forward
## tilt needs a refill after three, neutral special sends projectiles back, down
## special hits twice on both sides, side special only hits who is watching,
## and up special dashes wherever the stick points.
static func _gadget() -> FighterData:
	if _gadget_data:
		return _gadget_data
	var data := CAT.duplicate() as FighterData
	data.display_name = "Gadget"
	var moves := CAT.moveset.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Moveset
	data.moveset = moves
	moves.jab = _move("Straight", 24, [])
	moves.jab.projectiles = [_shot(8, Vector2(8, 8), Vector2(3, 0), 0.0, 40, 5.0)]
	moves.jab.projectiles[0].max_alive = 2
	moves.jab.projectiles[0].end_strength = 0.5
	moves.neutral_air = _move("Lob", 36, [])
	moves.neutral_air.projectiles = [_shot(6, Vector2(6, 10), Vector2(1.5, 1.0), 0.1, 90, 4.0)]
	moves.forward_tilt = _move("Supply", 20, [])
	moves.forward_tilt.projectiles = [_shot(5, Vector2(8, 8), Vector2(2, 0), 0.0, 12, 3.0)]
	moves.forward_tilt.supply = 3
	moves.refill = _move("Refill", 40, [])
	moves.refill.refill_frame = 30
	moves.neutral_special = _move("Mirror", 40, [_box(10, 20, Vector2(12, 8), 8.0, 2.0)])
	moves.neutral_special.hitboxes[0].reflects = true
	moves.neutral_special.continues_on_landing = true
	moves.down_special = _move("Both sides", 50, [_box(5, 8, Vector2(0, 8), 12.0, 6.0), _box(20, 23, Vector2(0, 8), 14.0, 7.0)])
	var second := moves.down_special.hitboxes[1]
	second.group = 1
	for hitbox in moves.down_special.hitboxes:
		hitbox.away = true
		hitbox.exact_damage = true
	moves.down_special.hitboxes[0].set_knockback = 20.0
	moves.down_special.hitboxes[0].base_knockback = 0.0
	second.jackpot_percent = 67
	second.jackpot = 2.0
	moves.side_special = _move("Look at me", 60, [_box(20, 24, Vector2(0, 8), 40.0, 10.0)])
	moves.side_special.hitboxes[0].only_if_watching = true
	moves.side_special.grown = 1.5
	moves.side_special.grown_from = 10
	moves.side_special.grown_to = 50
	moves.up_special = _move("Dash anywhere", 44, [])
	moves.up_special.motion_start = 8
	moves.up_special.motion_end = 22
	moves.up_special.motion_aim_speed = 4.0
	moves.up_special.motion_end_speed = 0.3
	moves.up_special.ends_in_helpless = true
	moves.up_special.ledge_grab_frame = 9
	_gadget_data = data
	return data


static var _contraption_data: FighterData

## Cat with the rest of what special moves can do. Specials: a trap, an armored
## lunge that catches and throws at once, and a creep that ends in a burst.
## Jab goes on for three beats, forward tilt shakes the ground, up tilt poisons,
## down tilt boosts the next hit, neutral air leaves a decoy behind.
static func _contraption() -> FighterData:
	if _contraption_data:
		return _contraption_data
	var data := CAT.duplicate() as FighterData
	data.display_name = "Contraption"
	var moves := CAT.moveset.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Moveset
	data.moveset = moves
	moves.neutral_special = _move("Trap", 30, [_box(10, 13, Vector2(12, 8), 7.0, 10.0)])
	moves.neutral_special.charge_frame = 8
	moves.neutral_special.charge_max = 100
	moves.neutral_special.charge_power = 2.0
	moves.neutral_special.charge_trigger = Vector3(12, 8, 5)
	moves.neutral_special.continues_on_landing = true
	moves.side_special = _move("Lunge", 44, [_box(8, 20, Vector2(9, 8), 6.0, 0.0)])
	moves.side_special.hitboxes[0].grab = true
	moves.side_special.hitboxes[0].special_catch = true
	moves.side_special.armor_from = 3
	moves.side_special.armor_to = 20
	moves.side_special.motion_start = 6
	moves.side_special.motion_end = 20
	moves.side_special.motion_velocity = Vector2(2.0, 0.0)
	moves.side_special.motion_end_speed = 0.2
	moves.side_special.one_motion_in_air = true
	moves.special_throw = _move("Slam", 50, [_box(10, 10, Vector2.ZERO, 1.0, 2.0), _box(20, 20, Vector2.ZERO, 1.0, 2.0), _box(30, 30, Vector2.ZERO, 1.0, 8.0)])
	moves.special_throw.hitboxes[2].angle = 45
	moves.special_throw.hitboxes[2].base_knockback = 60.0
	moves.special_throw.held_path = PackedFloat32Array([1, 10, 9, 5, -80, 0, 20, 0, 25, 0, 0, 180, 30, 12, 8, 0, 0, 360])
	moves.down_special = _move("Creep", 40, [_box(9, 12, Vector2(0, 6), 14.0, 12.0)])
	moves.down_special.hitboxes[0].away = true
	moves.down_special.charge_frame = 6
	moves.down_special.charge_max = 80
	moves.down_special.charge_speed = 0.8
	moves.down_special.low = 0.4
	moves.down_special.low_from = 4
	moves.down_special.low_to = 6
	moves.down_special.continues_on_landing = true
	moves.jab = _move("Beats", 90, [_box(6, 8, Vector2(8, 8), 7.0, 3.0), _box(36, 38, Vector2(8, 8), 9.0, 4.0), _box(66, 68, Vector2(8, 8), 11.0, 6.0)])
	for i in 3:
		moves.jab.hitboxes[i].group = i
		moves.jab.hitboxes[i].set_knockback = 5.0
		var part := MovePart.new()
		part.last_frame = 30 * (i + 1)
		if i < 2:
			part.press_from = 30 * i + 14
			part.press_to = 30 * i + 20
			part.on_the_beat = true
		moves.jab.parts.append(part)
	moves.forward_tilt = _move("Quake", 30, [_box(8, 10, Vector2(0, 2), 30.0, 6.0)])
	moves.forward_tilt.hitboxes[0].only_grounded = true
	moves.up_tilt = _move("Spit", 24, [])
	moves.up_tilt.projectiles = [_shot(8, Vector2(8, 8), Vector2(2, 0), 0.0, 50, 2.0)]
	moves.up_tilt.projectiles[0].hit.poison = 6
	moves.down_tilt = _move("Flex", 30, [])
	moves.down_tilt.boost = 1.5
	moves.down_tilt.boost_frame = 20
	moves.neutral_air = _move("Slip", 30, [])
	moves.neutral_air.intangible_from = 3
	moves.neutral_air.intangible_to = 20
	moves.neutral_air.projectiles = [_shot(4, Vector2(0, 8), Vector2.ZERO, 0.0, 60, 0.0)]
	moves.neutral_air.projectiles[0].decoy = true
	moves.neutral_air.motion_start = 4
	moves.neutral_air.motion_end = 14
	moves.neutral_air.motion_velocity = Vector2(-2.0, 0.0)
	_contraption_data = data
	return data


static var _carrier_data: FighterData

## A [method _contraption] that walks off with whoever it catches.
static func _carrier() -> FighterData:
	if not _carrier_data:
		_carrier_data = _contraption().duplicate() as FighterData
		_carrier_data.display_name = "Carrier"
		_carrier_data.moveset = _contraption().moveset.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Moveset
		_carrier_data.moveset.special_throw.carry_speed = 0.9
		for hitbox in _carrier_data.moveset.grab.hitboxes:
			hitbox.special_catch = true
	return _carrier_data


static var _oddity_data: FighterData

## Cat with the last of them. Specials: a roar that freezes, a charge that goes on
## while held, and a rage. Jab lets go when it hits, forward tilt is a nap, up tilt
## a cloud that stays, down tilt answers hits, the smashes vanish, bounce and roll,
## neutral air is a leap and a dive, forward air a gust, the dash attack runs through people.
static func _oddity() -> FighterData:
	if _oddity_data:
		return _oddity_data
	var data := CAT.duplicate() as FighterData
	data.display_name = "Oddity"
	var moves := CAT.moveset.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Moveset
	data.moveset = moves
	moves.neutral_special = _move("Roar", 40, [_box(10, 13, Vector2(10, 8), 14.0, 4.0)])
	moves.neutral_special.hitboxes[0].stun = 40
	moves.side_special = _move("Charge", 50, [_box(10, 22, Vector2(9, 8), 7.0, 6.0)])
	moves.side_special.motion_start = 10
	moves.side_special.motion_end = 18
	moves.side_special.motion_velocity = Vector2(1.5, 0.0)
	moves.side_special.motion_end_speed = 0.3
	moves.side_special.loop_from = 10
	moves.side_special.loop_to = 18
	moves.side_special.charge_max = 60
	moves.side_special.charge_power = 2.0
	moves.down_special = _move("Rage", 40, [])
	moves.down_special.condition_frame = 20
	moves.down_special.self_damage = 8.0
	moves.down_special.rage = 100
	moves.down_special.rage_speed = 1.2
	moves.down_special.rage_power = 1.25
	moves.jab = _move("Tag", 60, [_box(8, 12, Vector2(9, 8), 7.0, 5.0)])
	moves.jab.act_on_hit = true
	moves.forward_tilt = _move("Nap", 60, [_box(30, 33, Vector2(8, 8), 7.0, 8.0)])
	moves.forward_tilt.loop_from = 10
	moves.forward_tilt.loop_to = 20
	moves.forward_tilt.loop_rehits = true
	moves.forward_tilt.charge_max = 200
	moves.forward_tilt.heal_every = 5
	moves.forward_tilt.weak = 1.5
	moves.forward_tilt.weak_from = 10
	moves.forward_tilt.weak_to = 20
	moves.up_tilt = _move("Cloud", 24, [])
	moves.up_tilt.projectiles = [_shot(8, Vector2(14, 8), Vector2(1, 0), 0.0, 120, 2.0)]
	moves.up_tilt.projectiles[0].drag = 0.1
	moves.up_tilt.projectiles[0].rehit = 30
	moves.up_tilt.projectiles[0].solid = false
	moves.up_tilt.projectiles[0].max_alive = 1
	moves.up_tilt.projectiles[0].hit.radius = 8.0
	moves.up_tilt.projectiles[0].hit.set_knockback = 5.0
	moves.down_tilt = _move("Answer", 80, [_box(46, 49, Vector2(10, 8), 12.0, 6.0)])
	moves.down_tilt.counter_from = 4
	moves.down_tilt.counter_to = 34
	moves.down_tilt.counter_frame = 41
	moves.down_tilt.counter_takes = 0.5
	moves.down_tilt.counter_power = 1.2
	moves.down_tilt.intangible_from = 41
	moves.down_tilt.intangible_to = 50
	for last: int in [40, 80]:
		var part := MovePart.new()
		part.last_frame = last
		moves.down_tilt.parts.append(part)
	moves.forward_smash = _move("Vanish", 30, [])
	moves.forward_smash.condition_frame = 10
	moves.forward_smash.boost_frame = 10
	moves.forward_smash.boost = 1.4
	moves.forward_smash.fade = 100
	moves.up_smash = _move("Ball", 30, [])
	moves.up_smash.projectiles = [_shot(8, Vector2(8, 10), Vector2(1.5, 1), 0.1, 200, 3.0)]
	moves.up_smash.projectiles[0].bounces = 2
	moves.down_smash = _move("Dust", 30, [])
	moves.down_smash.projectiles = [_shot(8, Vector2(8, 4), Vector2(1.5, 0), 0.0, 200, 3.0)]
	moves.down_smash.projectiles[0].rolls = true
	moves.neutral_air = _move("Leap and dive", 50, [_box(16, 24, Vector2(8, 4), 7.0, 6.0)])
	moves.neutral_air.continues_on_landing = true
	moves.neutral_air.air_from = 14
	moves.neutral_air.motion_start = 14
	moves.neutral_air.motion_end = 24
	moves.neutral_air.motion_velocity = Vector2(1.5, -2.0)
	moves.down_air = moves.neutral_air.duplicate(true) as MoveData
	moves.down_air.air_from = 0
	var leap := MoveMotion.new()
	leap.start_frame = 4
	leap.end_frame = 13
	leap.velocity = Vector2(0.5, 2.0)
	leap.gravity = true
	moves.down_air.more_motions = [leap]
	moves.forward_air = _move("Gust", 40, [_box(8, 18, Vector2(12, 8), 12.0, 0.0)])
	moves.forward_air.hitboxes[0].wind = Vector2(1.5, 0.0)
	moves.forward_air.hitboxes[0].reflects = true
	moves.forward_air.continues_on_landing = true
	moves.up_throw = _move("Lift", 50, [_box(30, 30, Vector2.ZERO, 1.0, 4.0)])
	moves.up_throw.hitboxes[0].angle = 270
	moves.up_throw.motion_start = 5
	moves.up_throw.motion_end = 28
	moves.up_throw.motion_velocity = Vector2(0.3, 1.5)
	moves.back_air = _move("One, two", 70, [_box(6, 8, Vector2(8, 8), 7.0, 12.0)])
	moves.back_air.continues_on_landing = true
	for last: int in [30, 70]:
		var part := MovePart.new()
		part.last_frame = last
		part.press_from = 5 if last == 30 else 0
		part.press_to = 9 if last == 30 else 0
		moves.back_air.parts.append(part)
	moves.dash_attack = _move("Through", 40, [])
	moves.dash_attack.motion_start = 3
	moves.dash_attack.motion_end = 20
	moves.dash_attack.motion_velocity = Vector2(2.0, 0.0)
	moves.dash_attack.passes_through = true
	moves.dash_attack.motion_end_speed = 0.0
	_oddity_data = data
	return data


static func _move(name: String, frames: int, boxes: Array[HitboxData]) -> MoveData:
	var move := MoveData.new()
	move.display_name = name
	move.total_frames = frames
	move.hitboxes = boxes
	return move


static func _box(start: int, end: int, at: Vector2, radius: float, damage: float) -> HitboxData:
	var box := HitboxData.new()
	box.start_frame = start
	box.end_frame = end
	box.offset = at
	box.radius = radius
	box.damage = damage
	return box


static func _shot(at: int, offset: Vector2, velocity: Vector2, gravity: float, lifetime: int, damage: float) -> ProjectileData:
	var shot := ProjectileData.new()
	shot.spawn_frame = at
	shot.offset = offset
	shot.velocity = velocity
	shot.gravity = gravity
	shot.lifetime = lifetime
	shot.hit = _box(1, 1, Vector2.ZERO, 3.0, damage)
	return shot


## Presses buttons at given frames: [code]{frame: "attack"}[/code], with the stick held at [param stick].
func _press(at: Dictionary, stick := Vector2.ZERO) -> Callable:
	return func(f: int) -> InputFrame:
		var input := _input(stick if at.has(f) else Vector2.ZERO)
		if at.has(f):
			input.set(at[f], true)
		return input


func _test_projectiles() -> void:
	var gadget := _gadget()
	var data := gadget.moveset.jab.projectiles[0]
	var world := _world()
	var shooter := _add_fighter(world, gadget, Vector3(-3.0, 0.0, 0.0), _press({2: "attack"}))
	var victim := _add_fighter(world, CAT, Vector3(3.0, 0.0, 0.0), _press({}))
	shooter.facing = 1
	victim.facing = -1
	await _frames(10)
	_check(shooter.projectiles.size() == 1, "a jab with a projectile fires one on frame %d" % data.spawn_frame)
	var shot := shooter.projectiles[0]
	_near(shot.position.x, -30.0 + data.offset.x + data.velocity.x * shot.age, 0.01, "it flies %.0f units a frame" % data.velocity.x)
	var frames := 0
	while victim.last_hit == null and frames < 40:
		await physics_frame
		frames += 1
	_check(victim.last_hit != null and shooter.projectiles.is_empty(), "it hits once and is used up")
	if victim.last_hit:
		var strength := data.strength_after(shot.age)
		_near(victim.last_hit.damage, 5.0 * strength * SmashFormulas.FRESHNESS_BONUS * SmashFormulas.ONE_ON_ONE_DAMAGE, 0.01,
				"it weakens on the way (%.0f%% after %d frames)" % [strength * 100.0, shot.age])
		_check(shooter.hitlag_frames == 0 and victim.last_attacker == shooter, "only the victim freezes; the shooter gets the credit")
	world.free()

	# Shields and dodges work, solid ground stops it, and two is the limit.
	world = _world()
	shooter = _add_fighter(world, gadget, Vector3(-3.0, 0.0, 0.0), _press({2: "attack"}))
	victim = _add_fighter(world, CAT, Vector3(1.0, 0.0, 0.0), func(_f: int) -> InputFrame:
		var input := _input()
		input.shield = true
		return input)
	shooter.facing = 1
	await _frames(40)
	_check(victim.last_hit != null and victim.last_hit.shielded and victim.percent == 0.0, "a shield stops it")
	world.free()
	world = _world()
	shooter = _add_fighter(world, gadget, Vector3(-6.0, 0.0, 0.0), _press({2: "attack", 26: "attack", 50: "attack"}))
	shooter.facing = 1
	var most := 0
	for i in 70:
		await physics_frame
		most = maxi(most, shooter.projectiles.size())
	_check(most <= 2, "never more than two in the air (%d)" % most)
	await _frames(40)
	_check(shooter.projectiles.is_empty(), "they end after %d frames" % data.lifetime)
	world.free()
	world = _world()
	shooter = _add_fighter(world, gadget, Vector3(0.0, 1.3, 0.0), _press({2: "attack"}))
	shooter.facing = -1
	await _frames(9)
	_check(shooter.projectiles.size() == 1 and shooter.projectiles[0].velocity.x < 0.0, "it flies the way its maker faces")
	var lowest := INF
	for i in 80:
		await physics_frame
		for flying in shooter.projectiles:
			lowest = minf(lowest, flying.position.y)
	_check(shooter.projectiles.is_empty() and lowest > 0.0 and lowest < 5.0, "a falling one ends on the ground (lowest %.1f)" % lowest)
	world.free()


func _test_projectiles_meet_attacks() -> void:
	var gadget := _gadget()
	var world := _world()
	var shooter := _add_fighter(world, gadget, Vector3(-3.0, 0.0, 0.0), _press({2: "attack"}))
	var other := _add_fighter(world, gadget, Vector3(2.0, 0.0, 0.0), _press({8: "special"}))
	shooter.facing = 1
	other.facing = -1
	var turned := false
	for i in 60:
		await physics_frame
		turned = turned or not other.projectiles.is_empty()
	_check(turned and other.percent == 0.0, "a reflecting move sends a projectile back")
	_check(shooter.last_hit != null and shooter.last_attacker == other, "and it hits whoever fired it")
	world.free()
	world = _world()
	shooter = _add_fighter(world, gadget, Vector3(-3.0, 0.0, 0.0), _press({2: "attack"}))
	other = _add_fighter(world, CAT, Vector3(1.0, 0.0, 0.0), _press({14: "attack", 17: "attack", 20: "attack"}))
	shooter.facing = 1
	other.facing = -1
	await _frames(40)
	_check(shooter.projectiles.is_empty() and other.percent == 0.0, "an attack knocks a projectile out of the air")
	world.free()


func _test_supply_and_refill() -> void:
	var gadget := _gadget()
	var world := _world()
	var presses := {}
	for f in range(5, 400, 30):
		presses[f] = "attack"
	var fighter := _add_fighter(world, gadget, Vector3.ZERO, _press(presses, Vector2(0.7, 0.0)))
	var used: PackedStringArray = []
	fighter.state_changed.connect(func(state_name: StringName) -> void:
		if state_name == &"Supply" or state_name == &"Refill":
			used.append(state_name))
	await _frames(170)
	_check(" ".join(used) == "Supply Supply Supply Refill Supply", "three uses, then a refill (%s)" % " ".join(used))
	world.free()


func _test_special_hitboxes() -> void:
	var gadget := _gadget()
	for side: int in [1, -1]:
		for percent: float in [40.0, 61.4]:
			var world := _world()
			var attacker := _add_fighter(world, gadget, Vector3.ZERO, _press({2: "special"}, Vector2(0.0, -1.0)))
			var victim := _add_fighter(world, CAT, Vector3(side * 0.8, 0.0, 0.0), _press({}))
			attacker.facing = 1
			victim.percent = percent
			var hits: Array[HitInfo] = []
			victim.hit_taken.connect(func(info: HitInfo) -> void: hits.append(info))
			await _frames(60)
			_check(hits.size() == 2, "two groups hit twice (%d)" % hits.size())
			_near(victim.percent, percent + 13.0, 0.001, "exactly 6% and 7%")
			if hits.size() == 2:
				_check(cos(deg_to_rad(hits[1].angle)) * side > 0.0, "launched away on side %d" % side)
				_check(hits[1].jackpot == (percent > 60.0), "the jackpot needs the meter to show 67 (%.1f%%)" % (percent + 6.0))
				var plain := SmashFormulas.knockback(percent + 13.0, 7.0 * (1.0 + (SmashFormulas.FRESHNESS_BONUS - 1.0) * SmashFormulas.STALENESS_KNOCKBACK_SHARE),
						CAT.stats.weight, 100.0, 20.0, 0.0)
				_near(hits[1].knockback, plain * (2.0 if hits[1].jackpot else 1.0), 0.05, "jackpot knockback")
			world.free()
	for watching: bool in [true, false]:
		var world := _world()
		var attacker := _add_fighter(world, gadget, Vector3.ZERO, _press({2: "special"}, Vector2(1.0, 0.0)))
		var victim := _add_fighter(world, CAT, Vector3(2.0, 0.0, 0.0), _press({}))
		victim.facing = -1 if watching else 1
		var pill := attacker.get_hurt_pill()
		await _frames(16)
		_check(attacker.get_hurt_pill().is_equal_approx(pill * 1.5), "the attacker is a bigger target meanwhile")
		await _frames(20)
		_check((victim.last_hit != null) == watching, "it only hits who is watching (%s)" % watching)
		world.free()


## Holds the special button from frame 2 until [param until], with the stick at [param stick].
func _hold_special(until: int, stick := Vector2.ZERO, then := Vector2.ZERO) -> Callable:
	return func(f: int) -> InputFrame:
		var input := _input(stick if f == 2 else then if f > 2 and f < until else Vector2.ZERO)
		input.special = f >= 2 and f < until
		return input


## A trap waits as long as the button is held, snaps on whoever steps in, and hits harder the longer it waited.
func _test_special_trap() -> void:
	var trap := _contraption().moveset.neutral_special
	var world := _world()
	var owner := _add_fighter(world, _contraption(), Vector3.ZERO, _hold_special(90))
	var walker := _add_fighter(world, CAT, Vector3(4.0, 0.0, 0.0), func(f: int) -> InputFrame:
		return _input(Vector2(-0.6, 0.0) if f > 40 else Vector2.ZERO))
	owner.facing = 1
	var waited := 0
	var snapped_at := -1
	for i in 200:
		await physics_frame
		var attack := owner.current_attack()
		if attack and attack.is_charging():
			waited += 1
		elif waited > 0 and snapped_at < 0:
			snapped_at = i
			var gap := Units.to_units(walker.global_position.x - owner.global_position.x) - walker.get_hurt_radius()
			_check(gap <= trap.charge_trigger.x + trap.charge_trigger.z, "it snaps when somebody is in it (%.1f units away)" % gap)
		if walker.last_hit:
			break
	_check(waited > 40 and waited < 88, "it waits, but not until the button is let go (%d frames)" % waited)
	_check(walker.last_hit != null, "and bites who stepped in")
	if walker.last_hit:
		var strength := lerpf(1.0, 2.0, waited / 100.0)
		_near(walker.last_hit.damage, 10.0 * strength * SmashFormulas.FRESHNESS_BONUS * SmashFormulas.ONE_ON_ONE_DAMAGE, 0.3, "harder after %d frames" % waited)
	world.free()

	# With nobody around it closes when the button goes up, or by itself in the end. It falls meanwhile.
	for release: int in [30, 400]:
		world = _world()
		owner = _add_fighter(world, _contraption(), Vector3(0.0, 6.0, 0.0), _hold_special(release))
		waited = 0
		var top := owner.global_position.y
		for i in 160:
			await physics_frame
			var attack := owner.current_attack()
			waited += 1 if attack and attack.is_charging() else 0
		_near(waited, minf(release - 9.0, trap.charge_max), 2.0, "it waits until the button goes up, at most %d frames" % trap.charge_max)
		_check(owner.global_position.y < top - 1.0, "it falls while it waits in the air")
		world.free()


## An armored lunge takes a hit without flinching, catches through a shield and goes straight into its throw.
func _test_special_armor_and_throw() -> void:
	var world := _world()
	var owner := _add_fighter(world, _contraption(), Vector3(-1.4, 0.0, 0.0), _press({2: "special"}, Vector2(1.0, 0.0)))
	var victim := _add_fighter(world, CAT, Vector3(1.4, 0.0, 0.0), func(_f: int) -> InputFrame:
		var input := _input()
		input.shield = true
		return input)
	var hits: Array[HitInfo] = []
	victim.hit_taken.connect(func(info: HitInfo) -> void: hits.append(info))
	await _frames(6)
	var move := owner.moveset.side_special
	_check(owner.current_attack() != null and owner.current_attack().is_armored(), "the lunge is armored")
	var blow := HitInfo.new()
	blow.damage = 9.0
	blow.hitlag = 8
	owner.receive_hit(blow, victim.moveset.forward_tilt.hitboxes[0], victim)
	_check(owner.current_attack() != null and owner.percent == 9.0 and blow.armored and owner.hitlag_frames == 8, "it takes the damage and carries on")
	_check(not owner.current_attack().is_armored(), "once")
	var highest := 0.0
	for i in 90:
		await physics_frame
		if victim.state is GrabbedState:
			highest = maxf(highest, victim.global_position.y)
			_check(owner.state is ThrowState and (owner.state as ThrowState).slot == Moveset.SPECIAL_THROW, "no holding: straight into the throw")
	_check(hits.size() == 3 and victim.shield_hp > SmashFormulas.SHIELD_MAX - 5.0, "through the shield, and all three hits land (%d)" % hits.size())
	_check(hits.size() == 3 and hits[1].knockback == 0.0 and hits[2].knockback > 40.0, "only the last one launches")
	_near(highest, 2.0, 0.25, "held along the throw's path (up to %.2f m)" % highest)
	_check(owner.state is IdleState and not victim.state is GrabbedState, "both are free afterwards (%s)" % victim.state.state_name())
	_check(move.is_grab() and MoveBook.of(owner.moveset).get_profile(Moveset.SIDE_SPECIAL).damage == 8.0, "CPUs know what the catch is worth")
	world.free()

	# In the air, both sink slowly instead of dropping like stones.
	world = _world()
	owner = _add_fighter(world, _contraption(), Vector3(0.0, 5.0, 0.0), _press({2: "special"}, Vector2(1.0, 0.0)))
	victim = _add_fighter(world, CAT, Vector3(1.8, 4.6, 0.0), _press({}))
	var caught_at := INF
	for i in 60:
		await physics_frame
		if owner.state is ThrowState and caught_at == INF:
			caught_at = owner.global_position.y
	_check(caught_at < INF and owner.global_position.y > caught_at - 3.0, "caught in the air, they sink slowly (%.1f to %.1f m)" % [caught_at, owner.global_position.y])
	world.free()


## Walking off with somebody: the stick walks and turns, a button throws, mashing breaks free, and the edge is the end.
func _test_special_carry() -> void:
	for mashing: bool in [false, true]:
		var world := _world()
		var owner := _add_fighter(world, _carrier(), Vector3(-1.4, 0.0, 0.0), func(f: int) -> InputFrame:
			var input := _input(Vector2(1.0, 0.0) if f == 2 else Vector2(-1.0, 0.0) if f > 25 and f < 60 else Vector2.ZERO)
			input.special = f == 2
			input.attack = f == 62
			return input)
		var victim := _add_fighter(world, CAT, Vector3(1.0, 0.0, 0.0), func(f: int) -> InputFrame:
			var input := _input()
			input.attack = mashing and f > 24 and f % 4 == 0
			input.jump = mashing and f > 24 and f % 4 == 2
			return input)
		await _frames(24)
		_check(owner.state is CarryState and victim.state is GrabbedState, "the catch becomes a carry (%s)" % owner.state.state_name())
		var from := owner.global_position.x
		await _frames(30)
		if mashing:
			_check(not owner.state is CarryState and not victim.state is GrabbedState, "mashing breaks free (%s)" % victim.state.state_name())
			world.free()
			continue
		_check(owner.facing == -1 and owner.global_position.x < from - 1.5, "it walks where the stick points (%.1f m)" % (owner.global_position.x - from))
		_near(Units.to_units(victim.global_position.x - owner.global_position.x), -_carrier().moveset.special_throw.held_at(1)[0], 0.1, "with the other under its arm")
		await _frames(10)
		_check(owner.state is ThrowState, "and throws when it likes (%s)" % owner.state.state_name())
		var before := victim.global_position.x
		await _frames(60)
		_check(victim.global_position.x < before - 1.0 and victim.percent > 10.0, "the way it's facing")
		world.free()
	var world := _world()
	var edge := world.stage.ledges[0].global_position.x
	var owner := _add_fighter(world, _carrier(), Vector3(edge + 3.0, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input(Vector2(-1.0, 0.0) if f > 1 else Vector2.ZERO)
		input.special = f == 2
		return input)
	var victim := _add_fighter(world, CAT, Vector3(edge + 1.0, 0.0, 0.0), _press({}))
	victim.percent = 100.0
	await _frames(80)
	_check(owner.state is CarryState and owner.grounded and owner.global_position.x > edge - 0.5, "it stops at the edge (%s)" % owner.state.state_name())
	world.free()


## Flat on the ground it goes under a high attack, creeps where the stick points and bursts when the button goes up.
func _test_special_creep() -> void:
	var data := _contraption()
	var world := _world()
	var owner := _add_fighter(world, data, Vector3(-3.0, 0.0, 0.0), _hold_special(46, Vector2(0.0, -1.0), Vector2(1.0, 0.0)))
	var tall := owner.get_hurt_pill().y
	await _frames(20)
	var from := owner.global_position.x
	_check(owner.get_hurt_pill().y <= maxf(tall * 0.4, data.stats.radius * 2.0) + 0.01, "it lies low (%.1f of %.1f units)" % [owner.get_hurt_pill().y, tall])
	await _frames(20)
	_near(Units.to_units(owner.global_position.x - from), 16.0, 1.0, "it creeps 0.8 units a frame")
	await _frames(8)
	_check(owner.current_attack() != null and not owner.current_attack().is_charging(), "it bursts out when the button goes up")
	_check(is_equal_approx(owner.get_hurt_pill().y, tall), "at full height again")
	world.free()

	# It doesn't creep off the stage.
	world = _world()
	var edge := world.stage.ledges[1].global_position.x
	owner = _add_fighter(world, data, Vector3(edge - 1.0, 0.0, 0.0), _hold_special(80, Vector2(0.0, -1.0), Vector2(1.0, 0.0)))
	await _frames(78)
	_check(owner.grounded and owner.global_position.x < edge + 0.5, "it stops at the edge (%.1f, edge %.1f)" % [owner.global_position.x, edge])
	world.free()


## A move in parts goes on only for a press on the beat: neither mashing nor waiting works.
func _test_special_parts() -> void:
	var cases := {"on the beat": [[2, 18, 37], 3], "once": [[2, 18], 2], "left alone": [[2], 1], "too early": [[2, 9, 18], 1]}
	for label: String in cases:
		var presses := {}
		for f: int in cases[label][0]:
			presses[f] = "attack"
		var world := _world()
		var owner := _add_fighter(world, _contraption(), Vector3.ZERO, _press(presses))
		owner.facing = 1
		await _frames(1)
		var slots := {}
		var busy := 0
		for i in 100:
			await physics_frame
			var attack := owner.current_attack()
			if attack:
				busy += 1
				for hitbox in attack.active_hitboxes:
					slots[hitbox.data.group] = true
		_check(slots.size() == cases[label][1], "%s: %d parts (%d)" % [label, cases[label][1], slots.size()])
		_check(busy < 100, "%s: it ends (%d frames)" % [label, busy])
		if label == "left alone":
			_near(busy, 30.0, 1.0, "left alone it ends with its first part")
		world.free()


## A quake misses whoever is in the air. A boost makes the next hit harder, once.
func _test_special_quake_and_boost() -> void:
	for height: float in [0.0, 1.5]:
		var world := _world()
		var owner := _add_fighter(world, _contraption(), Vector3.ZERO, _press({6: "attack"}, Vector2(0.6, 0.0)))
		var victim := _add_fighter(world, CAT, Vector3(1.5, 0.0, 0.0), func(f: int) -> InputFrame:
			var input := _input()
			input.jump = height > 0.0 and f >= 5 and f < 14
			return input)
		await _frames(25)
		_check((victim.last_hit != null) == (height == 0.0), "a quake hits %s" % ("who stands" if height == 0.0 else "nobody in the air"))
		_check(owner.current_attack() != null, "it was a quake")
		world.free()

	var damages: Array[float] = []
	for boosted: bool in [false, true]:
		var world := _world()
		var owner := _add_fighter(world, _contraption(), Vector3.ZERO, func(f: int) -> InputFrame:
			var input := _input(Vector2(0.0, -0.6) if boosted and f == 2 else Vector2(0.6, 0.0) if f == 50 or f == 110 else Vector2.ZERO)
			input.attack = boosted and f == 2 or f == 50 or f == 110
			return input)
		var victim := _add_fighter(world, CAT, Vector3(1.5, 0.0, 0.0), _press({}))
		victim.hit_taken.connect(func(info: HitInfo) -> void: damages.append(info.damage))
		await _frames(40)
		_check(owner.boost == (1.5 if boosted else 1.0), "a boost waits for the next hit (%.1f)" % owner.boost)
		await _frames(110)
		_check(owner.boost == 1.0, "and is used up by it")
		world.free()
	_check(damages.size() == 4, "all four hits landed (%d)" % damages.size())
	if damages.size() == 4:
		_near(damages[2] / damages[0], 1.5, 0.001, "the boosted hit does 1.5 times the damage")
		_near(damages[3] / damages[1], 1.0, 0.001, "the one after it doesn't")


## Poison takes 1% at a time, doesn't add up, and ends with the stock.
func _test_special_poison() -> void:
	var world := _world()
	var owner := _add_fighter(world, _contraption(), Vector3(-2.0, 0.0, 0.0), _press({2: "attack", 60: "attack"}, Vector2(0.0, 0.6)))
	var victim := _add_fighter(world, CAT, Vector3(1.0, 0.0, 0.0), _press({}))
	owner.facing = 1
	var splashes: Array[float] = []
	victim.hit_taken.connect(func(info: HitInfo) -> void: splashes.append(info.damage))
	await _frames(45)
	_check(splashes.size() == 1 and victim.poison > 0, "the spit poisons (%d to come)" % victim.poison)
	await _frames(60)
	_check(splashes.size() == 2 and victim.poison <= 6, "a second dose doesn't add up (%d to come)" % victim.poison)
	var before := victim.percent
	var left := victim.poison
	await _frames(30 * 6 + 10)
	_check(victim.poison == 0, "it wears off")
	_near(victim.percent - before, float(left), 0.001, "1% at a time")
	_check(not victim.state is HitstunState, "without a flinch")
	victim.poison = 5
	victim.knock_out()
	victim.respawn()
	_check(victim.poison == 0, "a new stock starts clean")
	world.free()


## Whoever hits the decoy hangs in it for a moment. The one who left it behind can't be touched while it slips away.
func _test_special_decoy() -> void:
	var world := _world()
	var owner := _add_fighter(world, _contraption(), Vector3(0.0, 0.4, 0.0), _press({2: "attack"}))
	var attacker := _add_fighter(world, CAT, Vector3(1.0, 0.0, 0.0), _press({12: "attack"}, Vector2(-0.7, 0.0)))
	owner.facing = 1
	attacker.facing = -1
	await _frames(6)
	_check(owner.projectiles.size() == 1 and owner.is_intangible(), "it leaves a decoy and can't be touched")
	var stuck := 0
	for i in 40:
		await physics_frame
		stuck = maxi(stuck, attacker.hitlag_frames)
	_check(stuck >= SmashFormulas.DECOY_HITLAG_MIN - 1 and owner.percent == 0.0, "the attack hangs in the decoy (%d frames)" % stuck)
	_check(owner.projectiles.is_empty() and attacker.percent == 0.0, "which is gone then, and hurts nobody")
	var profile := MoveBook.of(owner.moveset).get_profile(Moveset.NEUTRAL_AIR)
	_check(not profile.shoots and not profile.has_hitboxes() and profile.evades, "CPUs don't take it for a weapon")
	world.free()


## A stunned fighter stands where it is and can do nothing for a while. The other one is free if its hit says so.
func _test_special_stun_and_let_go() -> void:
	var world := _world()
	var owner := _add_fighter(world, _oddity(), Vector3(-0.7, 0.0, 0.0), _press({2: "special"}))
	var victim := _add_fighter(world, CAT, Vector3(1.2, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.jump = f % 6 < 3
		return input if f > 14 else _input())
	owner.facing = 1
	var stunned := 0
	var from := victim.global_position.x
	for i in 80:
		await physics_frame
		if victim.state is HitstunState and victim.hitlag_frames == 0:
			stunned += 1
			_check(victim.grounded and absf(victim.global_position.x - from) < 0.05, "stunned on the spot")
	_near(stunned, 40.0, 1.0, "frozen for as long as the move says")
	_check(victim.percent > 0.0 and not victim.state is HitstunState, "and free again after")
	world.free()

	for case: String in ["hit", "shield", "miss"]:
		world = _world()
		owner = _add_fighter(world, _oddity(), Vector3(-0.7, 0.0, 0.0), _press({6: "attack"}))
		_add_fighter(world, CAT, Vector3(1.0 if case != "miss" else 6.0, 0.0, 0.0), func(_f: int) -> InputFrame:
			var input := _input()
			input.shield = case == "shield"
			return input)
		owner.facing = 1
		await _frames(5)
		var busy := 0
		for i in 90:
			await physics_frame
			busy += 1 if owner.current_attack() else 0
		_check(busy < 30 if case == "hit" else busy >= 59, "on a %s it's busy for %d frames" % [case, busy])
		world.free()


## A counter takes the blow, turns to whoever it was and gives back more. Left alone it just ends.
func _test_special_counter() -> void:
	for struck: bool in [true, false]:
		var world := _world()
		var owner := _add_fighter(world, _oddity(), Vector3.ZERO, _press({4: "attack"}, Vector2(0.0, -0.6)))
		var attacker := _add_fighter(world, CAT, Vector3(-1.3, 0.0, 0.0), _press({10: "smash"} if struck else {}))
		owner.facing = 1
		attacker.facing = 1
		var taken: Array[HitInfo] = []
		var given: Array[HitInfo] = []
		owner.hit_taken.connect(func(info: HitInfo) -> void: taken.append(info))
		attacker.hit_taken.connect(func(info: HitInfo) -> void: given.append(info))
		var busy := 0
		for i in 120:
			await physics_frame
			busy += 1 if owner.current_attack() else 0
			_check(not owner.state is HitstunState, "it doesn't flinch")
		if struck:
			_check(taken.size() == 1 and given.size() == 1, "one hit taken, one given (%d, %d)" % [taken.size(), given.size()])
			if taken.size() == 1 and given.size() == 1:
				_near(owner.percent, taken[0].damage * 0.5, 0.01, "it takes half of it")
				_check(given[0].damage >= taken[0].damage * 1.2 - 0.01, "and gives back more (%.1f for %.1f)" % [given[0].damage, taken[0].damage])
				_check(owner.facing == -1, "facing whoever it was")
		else:
			_near(busy, 40.0, 1.0, "left alone it ends")
		world.free()
	var profile := MoveBook.of(_oddity().moveset).get_profile(Moveset.DOWN_TILT)
	_check(profile.counters and not profile.has_hitboxes(), "CPUs know it only answers")
	_check(not profile.only_grounded and not profile.only_if_watching, "and that it answers anybody, anywhere")


## A move that goes on while the button is held goes further and hits harder, until it hits.
func _test_special_loop() -> void:
	var went: Array[float] = []
	var hurt: Array[float] = []
	for held: int in [4, 60]:
		var world := _world()
		var owner := _add_fighter(world, _oddity(), Vector3(-3.0, 0.0, 0.0), _hold_special(held, Vector2(1.0, 0.0)))
		await _frames(110)
		went.append(owner.global_position.x)
		_check(owner.current_attack() == null, "it ends")
		world.free()
		world = _world()
		owner = _add_fighter(world, _oddity(), Vector3(-2.0, 0.0, 0.0), _hold_special(held, Vector2(1.0, 0.0)))
		var victim := _add_fighter(world, CAT, Vector3(0.3 if held == 4 else 5.0, 0.0, 0.0), _press({}))
		await _frames(110)
		hurt.append(victim.percent)
		_check(owner.global_position.x < victim.global_position.x and owner.current_attack() == null, "hitting somebody ends it, too")
		world.free()
	_check(went[1] > went[0] + 4.0, "held, it goes further (%.1f, %.1f m)" % [went[0], went[1]])
	_check(hurt[0] > 5.0 and hurt[1] > hurt[0] * 1.4, "and hits harder (%.1f%%, %.1f%%)" % [hurt[0], hurt[1]])


## A nap heals, up to a limit per stock, and being woken hurts more.
func _test_special_nap() -> void:
	var world := _world()
	var owner := _add_fighter(world, _oddity(), Vector3.ZERO, func(f: int) -> InputFrame:
		var input := _input(Vector2(0.6, 0.0) if f == 5 else Vector2.ZERO)
		input.attack = f >= 5 and f < 90
		return input)
	owner.percent = 50.0
	await _frames(70)
	_check(owner.percent < 41.0 and owner.current_attack() != null, "it heals while it sleeps (%.0f%%)" % owner.percent)
	_check(owner.frailty() == 1.5, "and is easy to hurt")
	await _frames(110)
	_check(owner.current_attack() == null and owner.frailty() == 1.0, "it wakes up when the button is let go")
	var slept := owner.percent
	owner.healed = SmashFormulas.HEAL_LIMIT - 2
	owner.controller = ScriptedController.new(func(f: int) -> InputFrame:
		var input := _input(Vector2(0.6, 0.0) if f == 5 else Vector2.ZERO)
		input.attack = f >= 5 and f < 90
		return input)
	await _frames(120)
	_near(owner.percent, slept - 2.0, 0.01, "only so much in one life")
	owner.knock_out()
	owner.respawn()
	_check(owner.healed == 0, "and again in the next one")
	world.free()


## Rage costs something, makes it faster and stronger for a while, and ends. Out of sight ends with a harder hit.
func _test_special_conditions() -> void:
	var world := _world()
	var owner := _add_fighter(world, _oddity(), Vector3(-2.0, 0.0, 0.0), _press({2: "special"}, Vector2(0.0, -1.0)))
	var normal := _oddity().stats
	await _frames(35)
	_check(owner.percent == 8.0 and owner.rage_left > 0, "the rage hurts")
	_near(owner.stats.run_speed, normal.run_speed * 1.2, 0.0001, "it runs faster")
	_check(owner.power() == 1.25 and owner.stats.weight == normal.weight, "and hits harder")
	var saved := owner.save_state()
	await _frames(100)
	_check(owner.rage_left == 0 and owner.stats == normal and owner.power() == 1.0, "until it has calmed down")
	owner.load_state(saved, world.fighters)
	_check(owner.stats.run_speed > normal.run_speed, "going back in time brings the rage back")
	world.free()

	var damages: Array[float] = []
	for hidden: bool in [false, true]:
		world = _world()
		owner = _add_fighter(world, _oddity(), Vector3(-0.7, 0.0, 0.0), func(f: int) -> InputFrame:
			var input := _input()
			input.smash = hidden and f == 6
			input.cstick = Vector2(1.0, 0.0) if hidden and f == 6 else Vector2.ZERO
			input.attack = f == 60
			return input)
		var victim := _add_fighter(world, CAT, Vector3(1.0, 0.0, 0.0), _press({}))
		owner.facing = 1
		await _frames(50)
		_check((owner.fade_left > 0) == hidden, "faded: %d frames left" % owner.fade_left)
		await _frames(30)
		_check(owner.fade_left == 0 and owner.boost == 1.0, "a hit gives it away")
		damages.append(victim.percent)
		world.free()
	_check(damages[0] > 0.0, "it hits (%.1f)" % damages[0])
	_near(damages[1] / maxf(damages[0], 0.01), 1.4, 0.001, "the first hit from hiding is harder")
	world = _world()
	owner = _add_fighter(world, _oddity(), Vector3.ZERO, _press({}))
	owner.boost = 1.4
	owner.disappear(20)
	await _frames(25)
	_check(owner.fade_left == 0 and owner.boost == 1.0, "wait too long and the chance is gone")
	world.free()


## Projectiles that bounce, roll along the ground and off its end, and stay where they are.
func _test_special_projectiles() -> void:
	var world := _world()
	var owner := _add_fighter(world, _oddity(), Vector3(-4.0, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.cstick = Vector2(0.0, 1.0) if f == 4 else Vector2(0.0, -1.0) if f == 170 else Vector2.ZERO
		input.smash = f == 4 or f == 170
		return input)
	owner.facing = 1
	var lows := 0
	var rising := true
	for i in 160:
		await physics_frame
		if owner.projectiles.is_empty():
			continue
		var up := owner.projectiles[0].velocity.y > 0.0
		if up and not rising:
			lows += 1
		rising = up
	_check(lows == 2 and owner.projectiles.is_empty(), "it bounces twice and is gone (%d)" % lows)
	await _frames(20)
	_check(owner.projectiles.size() == 1, "the dust is on its way")
	var level := true
	var fell := false
	for i in 200:
		await physics_frame
		if owner.projectiles.is_empty():
			break
		var at := owner.projectiles[0].position
		if world.stage.ledges.all(func(ledge: StageLedge) -> bool: return at.x * ledge.side < Units.to_units(absf(ledge.global_position.x)) - 2.0):
			level = level and absf(at.y - 4.0) < 0.2
		elif at.y < -3.0:
			fell = true
	_check(level, "it follows the ground")
	_check(fell, "and falls where there is none")
	world.free()

	world = _world()
	owner = _add_fighter(world, _oddity(), Vector3(-2.0, 0.0, 0.0), _press({2: "attack"}, Vector2(0.0, 0.6)))
	owner.facing = 1
	var victim := _add_fighter(world, BEAR, Vector3(0.5, 0.0, 0.0), _press({}))
	var hits: Array[HitInfo] = []
	victim.hit_taken.connect(func(info: HitInfo) -> void: hits.append(info))
	await _frames(100)
	_check(owner.projectiles.size() == 1, "the cloud isn't used up")
	_check(hits.size() >= 2 and hits.size() <= 4, "it hits again and again, but not all the time (%d)" % hits.size())
	await _frames(60)
	_check(owner.projectiles.is_empty(), "and wears off")
	world.free()


## One that comes back: it hits everybody on both ways, follows its owner, turns
## around at a wall, and belongs to whoever sends it back.
func _test_boomerang() -> void:
	var data := _gadget().duplicate() as FighterData
	data.moveset = _gadget().moveset.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Moveset
	var bone := _shot(8, Vector2(8, 8), Vector2(5, 0), 0.0, 120, 3.0)
	bone.returns_after = 16
	bone.rehit = 999
	bone.hit.set_knockback = 1.0
	data.moveset.jab.projectiles = [bone]

	var world := _world()
	var owner := _add_fighter(world, data, Vector3(-3.0, 0.0, 0.0), _press({2: "attack"}))
	var near := _add_fighter(world, BEAR, Vector3(-0.6, 0.0, 0.0), _press({}))
	var far := _add_fighter(world, BEAR, Vector3(1.0, 0.0, 0.0), _press({}))
	owner.facing = 1
	var ways: Dictionary[Fighter, Array] = {near: [], far: []}
	for victim: Fighter in ways:
		victim.hit_taken.connect(func(_info: HitInfo) -> void: ways[victim].append(signf(owner.projectiles[0].velocity.x)))
	await _frames(9)
	var shot := owner.projectiles[0]
	var expected := bone.path(shot.position, shot.velocity, 60, 0.0, shot.age, bone.home_of(owner))
	var strays := 0.0
	var furthest := 0.0
	var flown := 0
	while not owner.projectiles.is_empty() and flown < 60:
		strays = maxf(strays, shot.position.distance_to(expected[mini(flown, expected.size() - 1)]))
		furthest = maxf(furthest, shot.position.x + 30.0 - bone.offset.x)
		await physics_frame
		flown += 1
	_check(flown < 40, "it comes back and is caught (after %d frames)" % flown)
	_near(furthest, 37.5, 0.1, "after turning around where it should")
	_check(strays < 0.1, "just as CPUs expect (%.2f units off)" % strays)
	_check(ways[near] == [1.0, -1.0], "it hits on its way out and on its way back (%s)" % [ways[near]])
	_check(ways[far].size() >= 1, "and goes through one fighter to the next (%s)" % [ways[far]])
	world.free()

	# Its owner walks away: it follows.
	world = _world()
	owner = _add_fighter(world, data, Vector3(1.0, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input(Vector2(-1.0, 0.0) if f > 30 else Vector2.ZERO)
		input.attack = f == 2
		return input)
	owner.facing = 1
	await _frames(20)
	_check(owner.projectiles.size() == 1, "it's on its way")
	await _frames(60)
	_check(owner.projectiles.is_empty() and owner.global_position.x < 0.0, "it finds its owner somewhere else")
	world.free()

	world = _world()
	owner = _add_fighter(world, data, Vector3(-2.0, 0.0, 0.0), _press({2: "attack"}))
	var wall := StaticBody3D.new()
	wall.collision_layer = PhysicsLayers.WORLD
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	wall.position = Vector3(1.0, 1.0, 0.0)
	world.stage.add_child(wall)
	owner.facing = 1
	furthest = -INF
	for i in 50:
		await physics_frame
		for flying in owner.projectiles:
			furthest = maxf(furthest, flying.position.x)
	_check(furthest < 5.1 and furthest > -5.0 and owner.projectiles.is_empty(), "a wall turns it around (%.1f)" % furthest)
	world.free()

	world = _world()
	owner = _add_fighter(world, data, Vector3(-2.0, 0.0, 0.0), _press({2: "attack"}))
	var other := _add_fighter(world, _gadget(), Vector3(1.5, 0.0, 0.0), _press({2: "special"}))
	owner.facing = 1
	other.facing = -1
	var turned := false
	for i in 80:
		await physics_frame
		turned = turned or not other.projectiles.is_empty()
	_check(turned and owner.percent > 0.0 and other.percent == 0.0, "sent back, it hits whoever threw it")
	_check(owner.projectiles.is_empty() and other.projectiles.is_empty(), "and returns to its new owner")
	world.free()


## A leap before the dive, which isn't needed in the air. Running right through somebody. Wind that pushes and doesn't hurt.
func _test_special_motions() -> void:
	var heights: Array[float] = []
	for slot: StringName in [Moveset.DOWN_AIR, Moveset.NEUTRAL_AIR]:
		var world := _world()
		var owner := _add_fighter(world, _oddity(), Vector3(0.0, 3.0, 0.0), _press({}))
		await _frames(1)
		var from := owner.global_position.y
		owner.start_attack(slot, owner.moveset.get_move(slot))
		var highest := 0.0
		var dived_at := -1
		for i in 60:
			await physics_frame
			highest = maxf(highest, owner.global_position.y - from)
			if dived_at < 0 and owner.velocity_self.y == -2.0:
				dived_at = i
		heights.append(highest)
		_check(dived_at >= 0 and (dived_at < 3) == (slot == Moveset.NEUTRAL_AIR), "it dives after %d frames" % dived_at)
		world.free()
	_check(heights[0] > 0.8 and heights[1] < 0.1, "up first (%.1f m), or straight down (%.1f m)" % [heights[0], heights[1]])

	var world := _world()
	var owner := _add_fighter(world, _oddity(), Vector3(-1.5, 0.0, 0.0), _press({}))
	var victim := _add_fighter(world, CAT, Vector3(0.0, 0.0, 0.0), _press({}))
	owner.facing = 1
	await _frames(2)
	owner.start_attack(Moveset.DASH_ATTACK, owner.moveset.get_move(Moveset.DASH_ATTACK))
	await _frames(20)
	_check(owner.global_position.x > 1.0 and absf(victim.global_position.x) < 0.12, "it runs through people (%.2f, they moved %.2f m)" % [owner.global_position.x, victim.global_position.x])
	world.free()

	for shielding: bool in [false, true]:
		world = _world()
		owner = _add_fighter(world, _oddity(), Vector3(-1.0, 0.3, 0.0), _press({}))
		victim = _add_fighter(world, CAT, Vector3(1.0, 0.0, 0.0), func(_f: int) -> InputFrame:
			var input := _input()
			input.shield = shielding
			return input)
		owner.facing = 1
		await _frames(2)
		owner.start_attack(Moveset.FORWARD_AIR, owner.moveset.get_move(Moveset.FORWARD_AIR))
		await _frames(40)
		_check(victim.global_position.x > 1.7 and victim.percent == 0.0, "the wind pushes %s along (%.1f m)" % ["a shield" if shielding else "somebody", victim.global_position.x])
		world.free()
	# With a little lift, too: that's no edge to stop at.
	world = _world()
	victim = _add_fighter(world, CAT, Vector3.ZERO, _press({}))
	await _frames(5)
	for i in 20:
		victim.velocity_push = Vector2(0.5, 0.05)
		await physics_frame
	_check(victim.global_position.x > 0.7, "a lift doesn't pin anybody to the ground (%.1f m)" % victim.global_position.x)
	world.free()

	world = _world()
	owner = _add_fighter(world, _oddity(), Vector3.ZERO, _press({}))
	victim = _add_fighter(world, CAT, Vector3(1.0, 0.0, 0.0), _press({}))
	owner.facing = 1
	await _frames(3)
	owner.catch_fighter(victim)
	(owner.state as HoldingState).hand_over(ThrowState.new(owner, victim, Moveset.UP_THROW, owner.moveset.up_throw))
	await _frames(28)
	_check(owner.state is ThrowState and victim.state is GrabbedState and owner.global_position.y > 2.5 and victim.global_position.y > 2.0,
			"a throw can take off with somebody (%.1f, %.1f m up)" % [owner.global_position.y, victim.global_position.y])
	await _frames(20)
	_check(victim.percent > 3.0 and victim.global_position.y < owner.global_position.y - 0.5, "and drops them (%.0f%%, %.1f m below)" % [victim.percent, owner.global_position.y - victim.global_position.y])
	world.free()

	# The press for the next part comes while the hit still freezes the attacker.
	for pressing: bool in [false, true]:
		world = _world()
		owner = _add_fighter(world, _oddity(), Vector3.ZERO, _press({12: "attack"} if pressing else {}))
		victim = _add_fighter(world, CAT, Vector3(1.0, 0.0, 0.0), _press({}))
		owner.facing = 1
		await _frames(2)
		owner.start_attack(Moveset.BACK_AIR, owner.moveset.back_air)
		await _frames(10)
		_check(owner.hitlag_frames > 0, "it has just hit (%d)" % owner.hitlag_frames)
		await _frames(42)
		_check((owner.current_attack() != null) == pressing, "a press during hitlag counts (%s)" % pressing)
		world.free()
	var gust := MoveBook.of(_oddity().moveset).get_profile(Moveset.FORWARD_AIR)
	_check(gust.blows and gust.reflects and not gust.has_hitboxes(), "CPUs know it's only wind")


func _test_aimed_motion() -> void:
	var gadget := _gadget()
	var move := gadget.moveset.up_special
	for test: Array in [[Vector2.ZERO, 3.0], [Vector2(1.0, 0.0), 3.0], [Vector2(-0.7, 0.7), 3.0], [Vector2(0.0, 1.0), 3.0],
			[Vector2(1.0, 0.0), 0.0], [Vector2(-0.7, 0.7), 0.0], [Vector2.ZERO, 0.0]]:
		var aim: Vector2 = test[0]
		var height: float = test[1]
		var world := _world()
		var fighter := _add_fighter(world, gadget, Vector3(0.0, height, 0.0), func(f: int) -> InputFrame:
			var input := _input(Vector2(0.0, 1.0) if f == 2 else aim if f > 2 else Vector2.ZERO)
			input.special = f == 2
			return input)
		await _frames(8)
		var from := Units.point_to_units(fighter.global_position)
		await _frames(10)
		var went := (Units.point_to_units(fighter.global_position) - from) / 10.0
		var expected := (aim.normalized() if aim != Vector2.ZERO else Vector2(0.0, 1.0)) * move.motion_aim_speed
		_check(went.distance_to(expected) < 0.5, "aimed %s from %.0f m it dashes %s (%s)" % [aim, height, expected, went])
		world.free()

#endregion


## Everybody has something to lose, and eyes to close.
func _test_reaction_data() -> void:
	for data in _load_roster():
		var name := data.display_name
		_check(EffectSprites.TILES.has(data.trinket), "%s drops something that's in the atlas (%s)" % [name, data.trinket])
		var model := data.model_scene.instantiate() as KeyframedFighterModel
		_check(model.eyes.size() >= 2 * FighterEyes.VALUES and model.lids.size() * FighterEyes.VALUES == model.eyes.size() * FighterEyes.COLORS, "%s has two eyes" % name)
		model.free()


## The effects watch a fight and never touch it: with them, without them, and with
## the display updated or not, the simulation ends up in the same state.
func _test_reactions_change_nothing() -> void:
	var roster := _load_roster()
	for run in 4:
		var ends: Array[Array] = []
		var most := 0
		for watched: bool in [false, true]:
			var simulation := _simulation(roster[run * 5 % roster.size()], roster[(run * 3 + 1) % roster.size()], true)
			await physics_frame
			simulation.begin(MatchRules.new(3, 7))
			var effects := FightEffects.new()
			var camera := FightCamera.new()
			if watched:
				simulation.stage.add_child(camera)
				simulation.stage.add_child(effects)
				camera.setup(simulation.stage, simulation.fighters)
				effects.setup(simulation.fighters, simulation.stage, camera)
			var a := _random_inputs(700 + run, 1500, 1)
			var b := _random_inputs(800 + run, 1500, 2)
			for frame in 1500:
				_step(simulation, a[frame], b[frame])
				if watched:
					for fighter in simulation.fighters:
						fighter.sync_visuals()
					effects.tick()
					most = maxi(most, effects.sprites.count())
				if frame % 300 == 299:
					simulation.fighters[frame % 2].global_position.x = 90.0
			ends.append(simulation.save_state())
			if not watched:
				effects.free()
				camera.free()
			simulation.stage.free()
		_check(ends[0] == ends[1], "effects leave the fight alone (%s)" % _first_difference(ends[0], ends[1]))
		_check(most > 8 and most <= EffectSprites.CAPACITY, "and there was something to see (%d sprites)" % most)


## Replayed frames repeat neither a hit nor a knockout on the screen.
func _test_reactions_once() -> void:
	var counts: Array[Array] = []
	for rolling: bool in [false, true]:
		var simulation := _simulation(CAT, BEAR, true)
		await physics_frame
		var seen := [0, 0]
		for fighter in simulation.fighters:
			fighter.hit_taken.connect(func(_info: HitInfo) -> void: seen[0] += 1)
			fighter.knocked_out.connect(func(_fighter: Fighter) -> void: seen[1] += 1)
		var a := _random_inputs(31, 1800, 1)
		var b := _random_inputs(32, 1800, 2)
		var states: Array[Array] = []
		for frame in 1800:
			states.append(simulation.save_state())
			_step(simulation, a[frame], b[frame])
			if rolling and frame % 6 == 5:
				simulation.load_state(states[frame - 5])
				for again in range(frame - 5, frame + 1):
					_step(simulation, a[again], b[again])
			if frame % 400 == 399:
				simulation.fighters[0].global_position.x = 90.0
		counts.append(seen)
		simulation.stage.free()
	_check(counts[0][0] >= 4 and counts[0][1] >= 4, "there were hits and knockouts (%s)" % [counts[0]])
	_check(counts[0] == counts[1], "each is announced once, replayed or not (%s, %s)" % counts)


## The sounds of a whole match: they leave it alone, what's to be heard is heard, and
## frames that are replayed (as online) don't say anything twice.
func _test_fight_sounds() -> void:
	var ends: Array[Array] = []
	var heard: Array[Dictionary] = []
	for run in 3:
		var count := {}
		var sounds: Sounds = null
		if run > 0:
			sounds = Sounds.new()
			root.add_child(sounds)
			sounds.played.connect(func(sound: StringName) -> void: count[sound] = count.get(sound, 0) + 1)
		var simulation := _simulation(CAT, BEAR, true)
		await physics_frame
		simulation.begin(MatchRules.new(2, 0))
		var listener := FightSounds.new()
		root.add_child(listener)
		listener.setup(simulation)
		var a := _random_inputs(31, 2400)
		var b := _random_inputs(35, 2400, 1)
		var states: Array[Array] = []
		for frame in 2400:
			states.append(simulation.save_state())
			_step(simulation, a[frame], b[frame])
			if run == 2 and frame % 6 == 5:
				simulation.load_state(states[frame - 5])
				for again in range(frame - 5, frame + 1):
					_step(simulation, a[again], b[again])
			if sounds:
				listener.tick()
				# Its clock is that of drawn frames.
				sounds._frame += 1
			# Right after a replay, or it would take it back.
			if frame in [899, 1499]:
				simulation.fighters[0].global_position.x = 90.0
		ends.append(simulation.save_state())
		heard.append(count)
		listener.free()
		if sounds:
			sounds.free()
		simulation.stage.free()
	_check(ends[0] == ends[1], "listening leaves the fight alone (%s)" % _first_difference(ends[0], ends[1]))
	_check(heard[1].get(&"countdown", 0) == 3 and heard[1].get(&"go", 0) == 2, "three counts, one go and one end (%s)" % heard[1])
	_check(heard[1].get(&"knockout", 0) == 2, "each knockout is heard")
	for sound: StringName in [&"swing", &"hit_light", &"jump", &"land", &"special"]:
		_check(heard[1].get(sound, 0) > 0, "%s is heard" % sound)
	_check(heard[1] == heard[2], "and the same when frames are replayed (%s, %s)" % [heard[1], heard[2]])


## Every sound has a file, every file is used, and every animal has a voice.
func _test_sound_files() -> void:
	var files: Array[StringName] = []
	for file in ResourceLoader.list_directory("res://audio/sfx/"):
		files.append(StringName(file.get_basename()))
	files.sort()
	var levels: Array[StringName] = Sounds._LEVELS.keys()
	levels.sort()
	_check(files == levels, "the files are the sounds the game knows")
	for data in _load_roster():
		_check(StringName(Sounds.VOICE + data.resource_path.get_file().get_basename()) in files, "%s has a voice" % data.display_name)
	for bus: StringName in [&"Music", &"Effects"]:
		_check(AudioServer.get_bus_index(bus) > 0, "there's a bus for %s" % bus)


func _test_volume_settings() -> void:
	GameOptions.reset()
	GameOptions.music_volume = GameOptions.step_volume(0.0, 3)
	GameOptions.effects_volume = GameOptions.step_volume(1.0, 1)
	_check(is_equal_approx(GameOptions.music_volume, 0.3) and GameOptions.effects_volume == 0.0, "after the loudest comes silence")
	_check(GameOptions.step_volume(0.0, -1) == 1.0, "and the other way round")
	Sounds.apply_volumes()
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "the buses follow")
	var config := ConfigFile.new()
	GameOptions.save(config)
	GameOptions.load_from(config)
	_check(is_equal_approx(GameOptions.music_volume, 0.3) and GameOptions.effects_volume == 0.0, "the volumes are remembered")
	config.set_value("options", "music_volume", "loud")
	config.set_value("options", "effects_volume", 7.0)
	GameOptions.load_from(config)
	_check(GameOptions.music_volume == GameOptions._MUSIC_VOLUME and GameOptions.effects_volume == 1.0, "nonsense isn't")
	GameOptions.reset()
	Sounds.apply_volumes()


## A hit says where it landed: that's where the effects go off.
func _test_contact_point() -> void:
	for facing: int in [1, -1]:
		var world := _world()
		var attacker := _add_fighter(world, BEAR, Vector3(-0.9 * facing, 0.0, 0.0), func(f: int) -> InputFrame:
			var input := _input()
			input.smash = f == 5
			return input)
		var victim := _add_fighter(world, CAT, Vector3(0.5 * facing, 0.0, 0.0), func(_f: int) -> InputFrame: return _input())
		attacker.facing = facing
		var hits: Array[HitInfo] = []
		victim.hit_taken.connect(func(info: HitInfo) -> void: hits.append(info))
		await _frames(60)
		_check(hits.size() == 1 and hits[0].at.is_finite(), "the hit has a place")
		if not hits.is_empty():
			var at := hits[0].at
			var body := Units.to_units(0.5) * facing
			_check(absf(at.x - body) <= victim.stats.radius + 6.0 and at.y >= -1.0 and at.y <= victim.stats.height + 1.0,
					"on the victim's body, facing %d (%s, body at %.1f)" % [facing, at, body])
			_check((at.x - body) * facing <= 0.5, "on the side that was hit")
		world.free()


## The crates come with the countdown and leave with it, and a rewind puts everybody
## back into theirs. The winner is told apart from the loser.
func _test_arrival() -> void:
	var simulation := _simulation(CAT, BEAR)
	await physics_frame
	simulation.begin(MatchRules.new(1, 7))
	var first := simulation.fighters[0]
	_check(first.arriving == 0 and Delivery.out_for(first) == -Delivery.OPEN, "the fight begins in a crate")
	var early: Array
	for i in FightSimulation.COUNTDOWN_FRAMES + 1:
		if i == 30:
			early = simulation.save_state()
		_step(simulation, 0, 0)
		if i < FightSimulation.COUNTDOWN_FRAMES - 1 and simulation.fighters[0].arriving < 0:
			_check(false, "still arriving on frame %d of the countdown" % i)
	_check(Delivery.OPEN + 60 < FightSimulation.COUNTDOWN_FRAMES, "everybody is out in time")
	_check(first.arriving == -1 and Delivery.out_for(first) > 1000, "and nobody arrives during the fight")
	var fighting := simulation.save_state()
	simulation.load_state(early)
	_check(first.arriving == simulation.phase_frame and first.arriving > 0, "rewinding shows the crates again")
	simulation.load_state(fighting)
	_check(first.arriving == -1, "and going on puts them away")
	simulation.fighters[1].global_position.x = 90.0
	for i in 5:
		_step(simulation, 0, 0)
	_check(simulation.phase == FightSimulation.Phase.OVER and first.cheering >= 0 and simulation.fighters[1].cheering == -1, "only the winner cheers")
	simulation.stage.free()


## Over the top, a double takes the bow: it's seen for less time than the real one is gone.
func _test_top_knockouts() -> void:
	var tiger := load(ROSTER_DIR + "tiger/tiger.tres") as FighterData
	var simulation := _simulation(tiger, tiger)
	await physics_frame
	simulation.begin(MatchRules.endless())
	var camera := FightCamera.new()
	var effects := FightEffects.new()
	simulation.stage.add_child(camera)
	simulation.stage.add_child(effects)
	camera.setup(simulation.stage, simulation.fighters)
	effects.setup(simulation.fighters, simulation.stage, camera)
	var victim := simulation.fighters[1]
	var double := effects._doubles[1]
	for falls in 2:
		victim.falls = falls
		victim.change_state(HitstunState.new(victim, 40, true))
		victim.global_position = Vector3(1.0, 90.0, 0.0)
		var shown := 0
		var gone := 0
		var finite := true
		for i in 90:
			_step(simulation, 0, 0)
			victim.sync_visuals()
			effects.tick()
			await process_frame
			gone += int(victim.state is KOState)
			shown += int(double.visible)
			finite = finite and double.global_transform.is_finite()
		_check(shown > 20 and shown <= gone and finite, "knockout %d over the top: seen for %d frames, gone for %d" % [falls + 1, shown, gone])
		_check(not double.visible, "and it leaves before the crate opens")
		_step(simulation, 0, 0)
		victim.spawn(Vector3.ZERO)
	effects.clear()
	_check(effects.sprites.count() == 0, "clearing takes everything off the screen")
	simulation.stage.free()


## Whoever falls into Angkor's lake or a flooded stone's pool splashes; new lives don't.
func _test_water_splashes() -> void:
	var tiger := load(ROSTER_DIR + "tiger/tiger.tres") as FighterData
	# Where it falls from (m), whether the stones are down, and whether there's water below.
	for case: Array in [[Vector2(10.0, -2.0), false, true], [Vector2(-3.84, 1.0), true, true], [Vector2(-3.84, 1.0), false, false], [Vector2(0.0, 1.0), true, false]]:
		var world := _world(_stage_scene("angkor"))
		var hazard := world.stage.hazard as SinkingHazard
		if case[1]:
			hazard.visit = 2
			hazard.frame = TimedHazard.wait_before(2) + TimedHazard.WARNING + 60
		var at: Vector2 = case[0]
		var fighter := _add_fighter(world, tiger, Vector3(at.x, at.y, 0.0), func(_f: int) -> InputFrame: return null)
		var effects := FightEffects.new()
		world.add_child(effects)
		await _frames(2)
		effects.setup([fighter] as Array[Fighter], world.stage, null)
		var drops := 0
		for i in 60:
			await physics_frame
			effects.tick()
			drops = maxi(drops, effects.sprites._bits.filter(func(bit: EffectSprites.Bit) -> bool: return bit.place == EffectSprites.TILES[&"drop"]).size())
		_check((drops > 0) == case[2], "from %s, stones %s: %d drops" % [at, "down" if case[1] else "up", drops])
		fighter.change_state(KOState.new(fighter))
		effects.tick()
		effects.sprites.clear()
		fighter.spawn(Vector3(0.0, 7.0, 0.0))
		effects.tick()
		_check(not effects.sprites._bits.any(func(bit: EffectSprites.Bit) -> bool: return bit.place == EffectSprites.TILES[&"drop"]), "a new life doesn't splash")
		world.free()


## The broken lintel has two readable landing surfaces and an open middle.
func _test_angkor_broken_gate() -> void:
	var world := _world(_stage_scene("angkor"))
	var west := world.stage.get_node("LintelWest") as SoftPlatform
	var east := world.stage.get_node("LintelEast") as SoftPlatform
	var model := world.ai_world.stage_model
	var intact := world.stage.get_node_or_null("Set/gate") as Node3D
	_check(not intact or not intact.visible, "Angkor: the intact arch is absent from the fight")
	_check(west.get_rect().end.x < 0.0 and east.get_rect().position.x > 0.0,
			"Angkor: the lintel fragments leave the middle open")
	for fragment: SoftPlatform in [west, east]:
		var top := fragment.get_top()
		var art := fragment.visual as MeshInstance3D
		_near((art.global_transform * art.get_aabb().end).y, top, 0.01, "Angkor: lintel art meets collision")
		_near(model.ground_below(Vector2(fragment.get_rect().get_center().x, 60.0)), Units.to_units(top),
				0.01, "Angkor: CPUs see the lintel fragment")
	_check(west.get_top() > east.get_top() and west.get_rect().size.x < east.get_rect().size.x,
			"Angkor: the left fragment is higher and shorter")
	_near(model.ground_below(Vector2(0.0, 60.0)), 0.0, 0.01, "Angkor: the only surface in the middle is the floor")
	world.free()


## The same visit counters pick both motions, their warnings and their rollback poses.
func _test_angkor_counterweight_visits() -> void:
	var world := _world(_stage_scene("angkor"))
	var hazard := world.stage.hazard as SinkingHazard
	var steps: Array[SoftPlatform] = [hazard.step_left, hazard.step_right]
	var stones: Array[StagePiece] = [hazard.stone_left, hazard.stone_right]
	var bubbles: Array[Spray] = [hazard.bubbles_left, hazard.bubbles_right]
	var dust: Array[Spray] = [hazard.dust_left, hazard.dust_right]
	for visit in 3:
		var strike := TimedHazard.wait_before(visit) + TimedHazard.WARNING
		var warning := [strike - 60, visit, strike - 60, 0]
		hazard.load_state(warning)
		hazard.sync_visuals()
		for side in 2:
			var sinks := visit == side or visit == 2
			_check(bubbles[side].visible == sinks and dust[side].visible != sinks,
					"Angkor: visit %d warns on side %d with the cue for its motion" % [visit, side])
			_check(steps[side].gone and steps[side].offset == Vector2.ZERO and stones[side].offset == Vector2.ZERO,
					"Angkor: neither stone moves during the warning")
		for i in 100:
			hazard.step([], 1.0)
		var active := hazard.save_state()
		world.ai_world.stage_model.refresh()
		for side in 2:
			var sinks := visit == side or visit == 2
			var platform := steps[side]
			_check((stones[side].offset.y < 0.0) == sinks and platform.gone == sinks,
					"Angkor: visit %d sinks a paver or lifts a step on side %d" % [visit, side])
			var mid := platform.get_rect().get_center().x
			var expected := -SinkingHazard.DEPTH if sinks else Units.to_units(platform.get_top())
			_near(world.ai_world.stage_model.ground_below(Vector2(mid, 15.0)), expected, 0.01,
					"Angkor: CPUs see the new height below the lintel")
			var art := platform.visual as MeshInstance3D
			_near((art.global_transform * art.get_aabb().end).y, platform.get_top(), 0.01,
					"Angkor: counterweight art moves with its collision")
		var raised := [steps[0].offset, steps[1].offset]
		hazard.load_state(warning)
		for i in 100:
			hazard.step([], 1.0)
		_check(hazard.save_state() == active and [steps[0].offset, steps[1].offset] == raised,
				"Angkor: rollback replays the same visit and motion")
		hazard.enabled = false
		hazard.step([], 1.0)
		hazard.sync_visuals()
		for side in 2:
			_check(steps[side].gone and steps[side].offset == Vector2.ZERO and stones[side].offset == Vector2.ZERO,
					"Angkor: turning hazards off restores the harmless pose")
			_check(not bubbles[side].visible and not dust[side].visible, "Angkor: hazards off hides both cues")
		hazard.enabled = true
	world.free()


## Grounded fighters stay on the paver while the separate counterweight rises.
## A fighter can jump through it, land on it and ride it back down.
func _test_angkor_counterweight_riders() -> void:
	var dry := await _meet_hazard("angkor", 0, 5, Vector2(3.84, 0.0), 440)
	_near(dry.highest, 0.0, 0.02, "Angkor: the lift doesn't carry a fighter off the dry paver")
	_check(dry.grounded == 440, "Angkor: the dry paver stays safe through the whole visit")
	var world := _world(_stage_scene("angkor"))
	var hazard := world.stage.hazard as SinkingHazard
	var strike := TimedHazard.wait_before(1) + TimedHazard.WARNING
	hazard.load_state([strike + 80, 1, strike + 80, 0])
	var rider := _add_fighter(world, CAT, Vector3(-3.84, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.jump = f == 5
		return input)
	await _frames(100)
	_check(rider.grounded, "Angkor: the fighter landed after jumping through the step")
	_near(rider.global_position.y, hazard.step_left.get_top(), 0.02, "Angkor: the fighter lands on the raised step")
	await _frames(180)
	_check(rider.grounded and hazard.step_left.get_top() > 0.12, "Angkor: the step still carries its rider on the way down")
	_near(rider.global_position.y, hazard.step_left.get_top(), 0.02, "Angkor: the rider descends with the step")
	await _frames(75)
	_check(hazard.step_left.gone and rider.grounded, "Angkor: the step retracts and leaves the fighter on the paver")
	_near(rider.global_position.y, 0.0, 0.02, "Angkor: the rider returns safely to the floor")
	world.free()


func _test_ko_and_respawn() -> void:
	var world := _world()
	var attacker := _add_fighter(world, BEAR, Vector3(-0.9, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.smash = f == 5
		return input)
	var victim := _add_fighter(world, CAT, Vector3(0.5, 0.0, 0.0), func(_f: int) -> InputFrame:
		return _input())
	attacker.facing = 1
	await _frames(2)
	victim.percent = 160.0
	await _frames(240)
	_check(victim.falls == 1, "a 160%% forward smash KOs (falls %d)" % victim.falls)
	_check(attacker.kos == 1, "the attacker is credited with the KO")
	_check(victim.state is RespawnState or victim.state is AirState, "victim respawned (%s)" % victim.state.state_name())
	_check(victim.percent < 1.0, "respawn resets damage")
	world.free()


func _load_stages() -> Array[StageData]:
	var stages: Array[StageData] = []
	for dir in DirAccess.get_directories_at("res://stages/"):
		if dir != "shared":
			stages.append(load("res://stages/%s/%s.tres" % [dir, dir]) as StageData)
	return stages


func _stage_scene(name: String) -> PackedScene:
	return load("res://stages/%s/%s.tscn" % [name, name]) as PackedScene


## Every stage can be loaded, stood on and recovered to, and its hazard gives
## 1.5-2 seconds of warning.
func _test_stage_list() -> void:
	for data in _load_stages():
		var world := _world(data.load_scene())
		var stage := world.stage
		var model := world.ai_world.stage_model
		_check(stage.ledges.size() >= 2 and stage.ledges.size() == model.grounds.size() * 2, "%s has a ledge at each end of every ground" % data.display_name)
		for i in stage.ledges.size():
			_check(stage.ledges[i].side == (-1 if i % 2 == 0 else 1), "%s lists its ledges from left to right" % data.display_name)
		_check((stage.hazard != null) == (not data.hazard_name.is_empty()), "%s names its hazard" % data.display_name)
		for i in 2:
			var fighter := _add_fighter(world, CAT, stage.spawn_point(i), func(_f: int) -> InputFrame: return null)
			await _frames(5)
			_check(fighter.grounded, "%s: spawn point %d is on the ground" % [data.display_name, i + 1])
		for ledge in stage.ledges:
			var corner := Units.point_to_units(ledge.global_position)
			_near(model.ground_below(corner + Vector2(-ledge.side, 1.0)), corner.y, 0.01, "%s: ground at the ledge" % data.display_name)
			_check(not model.is_over_ground(corner.x + ledge.side), "%s: none past it" % data.display_name)
		if stage.hazard:
			var warning := 0
			for i in 3600:
				if stage.hazard.danger_in() > 0:
					warning += 1
				elif stage.hazard.danger_in() == 0:
					break
				stage.hazard.step([], 1.0)
			_check(warning >= 90 and warning <= 120, "%s: the hazard warns for %d frames" % [data.display_name, warning])
		world.free()


## Puts a fighter on stage [param stage_name], [param before] frames ahead of the
## strike of visit [param visit], and plays [param frames] frames.
func _meet_hazard(stage_name: String, visit: int, before: int, at: Vector2, frames: int, enabled: bool = true) -> Dictionary:
	var world := _world(_stage_scene(stage_name))
	var hazard := world.stage.hazard as TimedHazard
	hazard.enabled = enabled
	hazard.visit = visit
	hazard.frame = TimedHazard.wait_before(visit) + TimedHazard.WARNING - before
	var fighter := _add_fighter(world, CAT, Vector3(at.x, at.y, 0.0), func(_f: int) -> InputFrame: return null)
	var result := {hits = 0, lowest = INF, highest = -INF, grounded = 0}
	fighter.hit_taken.connect(func(_info: HitInfo) -> void: result.hits += 1)
	for i in frames:
		await physics_frame
		result.lowest = minf(result.lowest, fighter.global_position.y)
		result.highest = maxf(result.highest, fighter.global_position.y)
		result.grounded += int(fighter.grounded)
	result.end = fighter.global_position
	result.falls = fighter.falls
	world.free()
	return result


## Each stage's hazard reaches the spots it should and leaves the others alone.
func _test_stage_hazards() -> void:
	# Stage, visit, where the fighter stands (m), hazard on, whether it's hit.
	var cases: Array[Array] = [
		["serengeti", 0, Vector2(0, 0), true, true], ["serengeti", 1, Vector2(6, 0), true, true],
		["serengeti", 0, Vector2(-6.2, 2.6), true, false], ["serengeti", 0, Vector2(3.25, 2.85), true, false],
		["serengeti", 0, Vector2(6.25, 5.15), true, false], ["serengeti", 0, Vector2(0, 0), false, false],
		["arctic", 0, Vector2(0, 0), true, true], ["arctic", 0, Vector2(4, 0), true, false], ["arctic", 0, Vector2(0, 0), false, false],
		["outback", 0, Vector2(0, 2.5), true, false], ["outback", 0, Vector2(-3.2, 0), true, false], ["outback", 0, Vector2(4, 0), true, false],
		["yellowstone", 0, Vector2(0, -0.56), true, true], ["yellowstone", 0, Vector2(0, 4.9), true, true], ["yellowstone", 0, Vector2(-4.6, 2.4), true, false],
		["yellowstone", 0, Vector2(3, 0), true, false], ["yellowstone", 0, Vector2(0, -0.56), false, false],
		["tokyo", 0, Vector2(3.4, 2.8), true, true], ["tokyo", 0, Vector2(-3.4, 2.8), true, false], ["tokyo", 1, Vector2(-3.4, 2.8), true, true],
		["tokyo", 0, Vector2(3.4, 0), true, false], ["tokyo", 0, Vector2(3.4, 2.8), false, false],
		["fenway", 0, Vector2(-6.3, 0), true, true], ["fenway", 1, Vector2(6.3, 0), true, true], ["fenway", 0, Vector2(0, 0), true, false],
		["fenway", 0, Vector2(-6.3, 0), false, false],
		["himalaya", 0, Vector2(7.7, 3.1), true, false], ["angkor", 0, Vector2(-3.84, 0), true, false],
	]
	for case in cases:
		var met := await _meet_hazard(case[0], case[1], 20, case[2], 190, case[3])
		_check((met.hits > 0) == case[4], "%s, visit %d, standing at %s%s: %s" % [case[0], case[1], case[2],
				"" if case[3] else ", hazard off", "hit" if case[4] else "not hit"])
		_check(met.hits <= 1 or case[0] == "arctic", "%s hits once per visit (%d)" % [case[0], met.hits])


## Ground that moves takes along who stands on it, and ground that's gone lets them fall.
func _test_stage_pieces() -> void:
	var sunk := await _meet_hazard("angkor", 0, 5, Vector2(-3.84, 0), 440)
	_near(sunk.lowest, -0.9, 0.02, "Angkor: the stone takes a fighter down with it")
	_near(sunk.end.y, 0.0, 0.02, "Angkor: and brings it back up")
	_check(sunk.grounded == 440, "Angkor: it never loses the ground (%d of 440 frames)" % sunk.grounded)
	var dry := await _meet_hazard("angkor", 0, 5, Vector2(0, 0), 100)
	_near(dry.lowest, 0.0, 0.02, "Angkor: the middle stays where it is")

	var dropped := await _meet_hazard("himalaya", 0, 5, Vector2(7.7, 3.1), 40)
	_check(dropped.lowest < 2.0, "Himalaya: the ledge breaks off under a fighter")
	var world := _world(_stage_scene("himalaya"))
	var crumble := world.stage.hazard as CrumbleHazard
	var ledge := crumble.ledge()
	crumble.frame = TimedHazard.wait_before(0) + TimedHazard.WARNING + 2
	await _frames(2)
	_check(ledge.gone and world.ai_world.stage_model.ground_below(Vector2(77, 40)) == -INF, "Himalaya: CPUs know that it's gone")
	crumble.frame = TimedHazard.wait_before(0) + TimedHazard.WARNING + CrumbleHazard.GONE - 2
	await _frames(4)
	_check(not ledge.gone, "Himalaya: it freezes over again")
	_near(world.ai_world.stage_model.ground_below(Vector2(77, 40)), 31.0, 0.01, "Himalaya: CPUs know that too")
	world.free()

	# The beam in Tokyo and a floe in the Arctic carry a fighter who does nothing.
	for case: Array in [["tokyo", "Beam", Vector2(0, 5.1)], ["arctic", "FloeLeft", Vector2(-10.8, -1.0)]]:
		world = _world(_stage_scene(case[0]))
		var piece := world.stage.get_node(case[1]) as StagePiece
		var rider := _add_fighter(world, CAT, Vector3(case[2].x, case[2].y, 0.0), func(_f: int) -> InputFrame: return null)
		await _frames(10)
		var from := rider.global_position.x - piece.global_position.x
		var travelled := 0.0
		for i in 400:
			await physics_frame
			travelled = maxf(travelled, absf(piece.offset.x))
		_check(travelled > 8.0, "%s: the platform moves (%.1f units)" % [case[0], travelled])
		_near(rider.global_position.x - piece.global_position.x, from, 0.01, "%s: the rider stays in place on it" % case[0])
		_check(rider.grounded, "%s: and stays on it" % case[0])
		world.free()


func _test_himalaya_high_pass() -> void:
	var world := _world(_stage_scene("himalaya"))
	world.stage.hazard.enabled = false
	var ridge := world.stage.hazard as CrumbleHazard
	var model := world.ai_world.stage_model
	var east_ledge := world.stage.ledges[1].global_position
	_near(model.ground_below(Vector2(56.0, 9.0), true), east_ledge.y * Units.PER_METER, 0.01,
			"Himalaya: the east grab point meets the raised deck")
	_near(model.ground_below(Vector2(-40.0, 9.0), true), 0.0, 0.01, "Himalaya: the west deck stays low")
	var visual_box := ridge.shoulder.transform * ridge.shoulder.get_aabb()
	_near(east_ledge.y, ridge.shoulder.get_parent_node_3d().to_global(visual_box.end).y, 0.01,
			"Himalaya: the visible shoulder matches the ledge height")
	var fighter := _add_fighter(world, CAT, Vector3(1.7, 0.0, 0.0), _press({}))
	fighter.controller = ScriptedController.new(func(f: int) -> InputFrame:
		var target := 4.1 if f < 65 else 7.65
		var steer := clampf((target - fighter.global_position.x) * 1.7, -0.85, 0.85)
		var input := _input(Vector2(steer if f >= 5 else 0.0, 0.0))
		input.jump = f == 5 or (f >= 65 and f < 83)
		return input)
	await _frames(60)
	_check(fighter.grounded, "Himalaya: a short hop from the lower deck lands on the shoulder")
	_near(fighter.global_position.y, east_ledge.y, 0.03, "Himalaya: shoulder landing height")
	await _frames(75)
	_check(fighter.grounded, "Himalaya: a jump from the shoulder reaches the east cornice")
	_near(fighter.global_position.y, ridge.right.get_top(), 0.03, "Himalaya: east cornice landing height")
	world.free()


func _test_himalaya_claim_the_crack() -> void:
	var world := _world(_stage_scene("himalaya"))
	var ridge := world.stage.hazard as CrumbleHazard
	var west := _add_fighter(world, CAT, Vector3(-8.5, 1.9, 0.0), _press({}))
	var east := _add_fighter(world, CAT, Vector3(8.7, 3.1, 0.0), _press({}))
	await _frames(4)
	world.set_physics_process(false)
	var quiet := ridge.save_state()
	_check(ridge.left.carries(west) and ridge.right.carries(east), "Himalaya: both fighters stand on the outer tips")
	var wait := TimedHazard.wait_before(0)
	ridge.frame = wait - CrumbleHazard.CLAIM_WINDOW - 1
	ridge.step([east, west], 1.0)
	ridge.sync_visuals()
	_check(ridge.claim_left.visible and ridge.claim_right.visible and ridge.danger_in() < 0,
			"Himalaya: both frosted tips show before the regular warning")
	var claiming := ridge.save_state()
	# An interrupted hold cannot be combined with a later one; an airborne fighter does not hold a tip.
	for i in CrumbleHazard.CLAIM_HOLD - 2:
		ridge.step([west], 1.0)
	west.grounded = false
	ridge.step([west], 1.0)
	west.grounded = true
	ridge.step([west], 1.0)
	_check(ridge.ledge() == ridge.right, "Himalaya: leaving a tip clears its hold progress")
	ridge.load_state(claiming)
	for i in CrumbleHazard.CLAIM_HOLD - 2:
		ridge.step([east, west], 1.0)
	var almost: Array = bytes_to_var(var_to_bytes(ridge.save_state()))
	var integer_fields := 0
	for value: Variant in almost:
		integer_fields += int(value is int)
	_check(almost.size() == quiet.size() and almost.size() == integer_fields,
			"Himalaya: snapshots keep a fixed number of integer counters for netcode checksums")
	ridge.step([east, west], 1.0)
	var locked := ridge.save_state()
	ridge.sync_visuals()
	_check(ridge.ledge() == ridge.left and ridge.claim_left.visible and not ridge.claim_right.visible,
			"Himalaya: the lower slot wins simultaneous holds, independent of fighter array order")
	ridge.load_state(almost)
	ridge.step([west, east], 1.0)
	_check(ridge.save_state() == locked, "Himalaya: replay preserves the claim's progress and outcome")
	for i in wait - ridge.frame:
		ridge.step([east], 1.0)
	_check(ridge.danger_in() == 105 and ridge.ledge() == ridge.left,
			"Himalaya: an early lock still gives the locked shelf its full 105-frame warning")
	for i in TimedHazard.WARNING - 1:
		ridge.step([east], 1.0)
	_check(ridge.danger_in() == 1 and not ridge.left.gone, "Himalaya: the claimed shelf stays solid until the strike")
	ridge.step([east], 1.0)
	_check(ridge.left.gone and not ridge.right.gone, "Himalaya: only the locked shelf breaks")
	ridge.enabled = false
	ridge.step([east, west], 1.0)
	ridge.sync_visuals()
	_check(not ridge.left.gone and not ridge.right.gone and ridge.step_piece.gone and ridge.ledge() == ridge.right
			and not ridge.claim_left.visible and not ridge.claim_right.visible,
			"Himalaya: disabling clears the actively claimed hazard and restores the shelves")
	ridge.enabled = true
	for i in 3:
		ridge.visit = i
		ridge.frame = TimedHazard.wait_before(i) - 1
		ridge.step([], 1.0)
		_check(ridge.danger_in() == 105 and ridge.ledge() == (ridge.left if i == 1 else ridge.right),
				"Himalaya: an unclaimed visit uses the east-west-east fallback at %d" % i)
	world.free()


func _test_himalaya_falling_switchback() -> void:
	for visit in 2:
		var world := _world(_stage_scene("himalaya"))
		var ridge := world.stage.hazard as CrumbleHazard
		var piece := ridge.step_piece
		var start := TimedHazard.wait_before(visit) + TimedHazard.WARNING
		var before: Array = [0, visit, start + CrumbleHazard.FRAGMENT_FALL - 1, 0, 0, 0, 0]
		ridge.load_state(before)
		ridge.sync_visuals()
		_check(piece.gone and ridge.fragment.visible, "Himalaya: airborne fragment has no collision")
		ridge.step([], 1.0)
		ridge.sync_visuals()
		world.ai_world.stage_model.refresh()
		var step_rect := piece.get_rect()
		var landed := ridge.save_state()
		var feet := Vector3(Units.to_meters(step_rect.get_center().x), piece.get_top(), 0.0)
		_check(not piece.gone and absf(feet.x) < 5.0 and signf(feet.x) == (1.0 if visit == 0 else -1.0),
				"Himalaya: fragment lands inboard of the shelf that broke")
		_near(feet.y, ridge.fragment.position.y, 0.01, "Himalaya: landing collision and mesh share a top")
		_near(world.ai_world.stage_model.ground_below(Units.point_to_units(feet)), step_rect.end.y, 0.01,
				"Himalaya: CPU model sees the settled step")
		ridge.load_state(before)
		_check(piece.gone, "Himalaya: rollback before impact removes the platform")
		ridge.step([], 1.0)
		_check(ridge.save_state() == landed and piece.get_rect() == step_rect, "Himalaya: replay restores the landing exactly")
		var drop := [false]
		var rider := _add_fighter(world, CAT, feet, func(_f: int) -> InputFrame:
			return _input(Vector2(0.0, -1.0 if drop[0] else 0.0)))
		await _frames(24)
		_check(rider.grounded and piece.carries(rider), "Himalaya: a fighter stays on the step as it slides")
		_near(rider.global_position.x, Units.to_meters(piece.get_rect().get_center().x), 0.025,
				"Himalaya: the step carries the fighter inboard")
		drop[0] = true
		await _frames(35)
		_check(rider.grounded and rider.global_position.y < feet.y - 0.5, "Himalaya: fighters can drop through the step")
		ridge.frame = start + CrumbleHazard.STEP_END - 1
		ridge.step([], 1.0)
		ridge.sync_visuals()
		_check(piece.gone and not ridge.fragment.visible, "Himalaya: the temporary step expires before the shelf returns")
		ridge.reset()
		_check(piece.gone and not ridge.left.gone and not ridge.right.gone and piece.offset == Vector2.ZERO,
				"Himalaya: reset leaves no collision or displacement from the step")
		world.free()


## Running over the seams between a deck and its loose pieces is like running on one floor.
func _test_stage_seams() -> void:
	for case: Array in [["arctic", 6.0], ["angkor", 6.6]]:
		for data: FighterData in [CAT, BULL]:
			var world := _world(_stage_scene(case[0]))
			var fighter := _add_fighter(world, data, Vector3(-case[1], 0.0, 0.0), func(f: int) -> InputFrame:
				var input := InputFrame.new()
				input.stick = Vector2(1.0 if f > 5 else 0.0, 0.0)
				return input)
			await _frames(30)
			var worst := 0.0
			var slowest := INF
			for i in 200:
				var before := fighter.global_position.x
				await physics_frame
				if fighter.global_position.x > case[1]:
					break
				worst = maxf(worst, absf(fighter.global_position.y))
				slowest = minf(slowest, Units.to_units(fighter.global_position.x - before))
			_check(fighter.global_position.x > case[1], "%s runs across the %s stage" % [data.display_name, case[0]])
			_check(worst < 0.02 and slowest > 1.0, "%s doesn't trip over the seams (%.3f m, slowest %.2f)" % [data.display_name, worst, slowest])
			world.free()


## The bowl is one continuous ground for recovery, with a short-hop exit on either side.
func _test_yellowstone_mineral_bowl() -> void:
	for side: float in [-1.0, 1.0]:
		var world := _world(_stage_scene("yellowstone"))
		world.stage.hazard.enabled = false
		var model := world.ai_world.stage_model
		_near(model.ground_below(Vector2(side * 13.6, 1.0), true), -2.7, 0.01, "Yellowstone bowl: CPU sees the lip step")
		_near(model.ground_below(Vector2.ZERO, true), -5.6, 0.01, "Yellowstone bowl: CPU sees the floor")
		_check(not model.is_offstage(Vector2(0.0, -5.6)) and model.grounds.size() == 1,
				"Yellowstone bowl: floor is onstage, with no interior ledges")
		_near(world.stage.hazard.danger_zone().position.y, -5.6, 0.01, "Yellowstone bowl: jet warning starts at the floor")
		var fighter := _add_fighter(world, BULL, Vector3.ZERO, func(frame: int) -> InputFrame:
			var input := _input(Vector2(side if frame >= 19 and frame <= 42 else 0.0, 0.0))
			input.jump = frame == 19
			return input)
		await _frames(18)
		_near(fighter.global_position.y, -0.56, 0.02, "Yellowstone bowl: a heavy fighter lands on the floor")
		await _frames(38)
		_check(fighter.grounded and fighter.global_position.x * side > 1.65,
				"Yellowstone bowl: a heavy fighter short-hops out to side %.0f (%s)" % [side, fighter.global_position])
		_near(fighter.global_position.y, 0.0, 0.02, "Yellowstone bowl: the outer terrace is at its original height")
		world.free()
		world = _world(_stage_scene("yellowstone"))
		world.stage.hazard.enabled = false
		_add_cpu(world, CAT, Vector3(side * 4.5, 0.0, 0.0), 3, CpuController.Mode.STAND)
		_add_cpu(world, BULL, Vector3(0.0, -0.56, 0.0), 9, CpuController.Mode.FIGHT)
		for i in 420:
			await physics_frame
			if world.fighters[0].percent > 0.0:
				break
		_check(world.fighters[0].percent > 0.0 and world.fighters[1].falls == 0,
				"Yellowstone bowl: a heavy CPU leaves the bowl and hits its opponent on side %.0f" % side)
		world.free()


## Steam begins after the jet, carries airborne fighters locally without damage or a jump,
## is included in both prediction paths, and follows the hazard through rollback and disable.
func _test_yellowstone_aftersteam() -> void:
	var world := _world(_stage_scene("yellowstone"))
	world.set_physics_process(false)
	var hazard := world.stage.hazard as GeyserHazard
	var fighter := _add_fighter(world, CAT, Vector3(0.0, 0.6, 0.0), func(_frame: int) -> InputFrame: return null)
	var standing := _add_fighter(world, BULL, Vector3(0.0, -0.56, 0.0), func(_frame: int) -> InputFrame: return null)
	var outside := _add_fighter(world, CAT, Vector3(2.1, 0.6, 0.0), func(_frame: int) -> InputFrame: return null)
	fighter.jumps_used = 1
	var sim := FightSimulation.new(world.stage, world.fighters)
	var first := TimedHazard.wait_before(0) + TimedHazard.WARNING + GeyserHazard.COLLAPSED
	hazard.load_state([first - 1, 0, first - 1, 0])
	hazard.sync_visuals()
	_check(world.stage.updraft_frames == 0 and not hazard.aftersteam.visible, "Yellowstone: no lift while the jet is collapsing")
	hazard.step([], 1.0)
	hazard.sync_visuals()
	var checkpoint := sim.save_state()
	var model := world.ai_world.stage_model
	world.ai_world.capture()
	_check(hazard.aftersteam.visible and not hazard.jet.visible and hazard.danger_in() < 0,
			"Yellowstone: visible harmless steam starts after the jet")
	_check(model.updraft_frames == GeyserHazard.AFTERSTEAM_LENGTH, "Yellowstone: CPU sees the duration of the updraft")
	var snapshot := world.ai_world.view(0, 0)
	var body := Predict.body_from(snapshot)
	var path := PackedVector2Array()
	var frames := GeyserHazard.AFTERSTEAM_LENGTH + 20
	Predict.trajectory(snapshot, frames, model, path)
	var rise_error := 0.0
	var landing_error := 0.0
	var peak := 0.0
	var jumps_at_peak := 0
	var middle_checksum := 0
	for i in frames:
		await physics_frame
		if not body.grounded:
			Predict.air_frame(body, model, 0.0, false, i)
		sim.step()
		var at := Units.point_to_units(fighter.global_position)
		var error := maxf(body.position.distance_to(at), path[i + 1].distance_to(at))
		if i < GeyserHazard.AFTERSTEAM_LENGTH:
			rise_error = maxf(rise_error, error)
		else:
			landing_error = maxf(landing_error, error)
		if at.y > peak:
			peak = at.y
			jumps_at_peak = fighter.jumps_used
		if i == 59:
			middle_checksum = FightSimulation.checksum(sim.save_state())
	_check(rise_error < 0.4, "Yellowstone: both CPU predictors match the ride (off by %.2f units)" % rise_error)
	# Godot snaps to a platform just before projection alone would touch it.
	_check(landing_error < 1.7, "Yellowstone: both predictions land after expiry (off by %.2f units)" % landing_error)
	_check(peak > 52.0 and peak < 67.0 and jumps_at_peak == 1 and fighter.percent == 0.0 and fighter.falls == 0,
			"Yellowstone: the harmless ride clears the crown and caps below 6.7 m (peak %.2f units)" % peak)
	_near(fighter.global_position.y, 4.9, 0.02, "Yellowstone: the fighter lands on the crown when the steam stops")
	_near(standing.global_position.y, -0.56, 0.02, "Yellowstone: grounded fighters are not lifted")
	_near(outside.global_position.y, 0.0, 0.02, "Yellowstone: fighters beside the steam are not lifted")
	hazard.sync_visuals()
	_check(not hazard.aftersteam.visible and world.stage.updraft_frames == 0, "Yellowstone: steam and lift end together")
	sim.load_state(checkpoint)
	for i in 60:
		await physics_frame
		sim.step()
	_check(FightSimulation.checksum(sim.save_state()) == middle_checksum, "Yellowstone: rollback reproduces the updraft")
	sim.load_state(checkpoint)
	hazard.enabled = false
	hazard.sync_visuals()
	model.refresh()
	_check(not hazard.aftersteam.visible and model.updraft_frames == 0, "Yellowstone: hazards off hides steam and disables lift even mid-visit")
	for i in 15:
		await physics_frame
		sim.step()
	_check(_feet_units(fighter) < 6.0, "Yellowstone: the same airborne fighter falls normally with hazards off")
	world.free()


## The Arctic's ice is slippery, and its gusts push everyone the same way.
func _test_ice_and_wind() -> void:
	var slides: Array[float] = []
	for name: String in ["arctic", "yellowstone"]:
		var world := _world(_stage_scene(name))
		var fighter := _add_fighter(world, CAT, Vector3(-4.2, 0.0, 0.0), func(_f: int) -> InputFrame: return null)
		await _frames(5)
		fighter.velocity_self.x = -1.6
		await _frames(120)
		slides.append(-Units.to_units(fighter.global_position.x) - 42.0)
		world.free()
	_near(slides[0] / slides[1], 2.5, 0.25, "ice is 2.5 times as slippery (%.1f against %.1f units)" % [slides[0], slides[1]])
	var blown := await _meet_hazard("arctic", 1, 1, Vector2(-5, 0), 100)
	_check(blown.end.x > -4.0 and blown.hits == 0, "a gust pushes to the right (%.1f m)" % (blown.end.x + 5.0))
	blown = await _meet_hazard("arctic", 3, 1, Vector2(5, 0), 100)
	_check(blown.end.x < 4.0, "the next one pushes to the left (%.1f m)" % (blown.end.x - 5.0))
	blown = await _meet_hazard("arctic", 1, 1, Vector2(-5, 0), 100, false)
	_near(blown.end.x, -5.0, 0.01, "no gusts with hazards off")


## Either bank is reachable from the shelf, and the alternating ferry carries
## fighters across the gap and back as the flood drains.
func _test_outback_routes() -> void:
	for direction: int in [-1, 1]:
		var world := _world(_stage_scene("outback"))
		var hazard := world.stage.hazard as FloodHazard
		hazard.enabled = false
		var shelf := world.stage.get_node("SmugglersShelf") as SoftPlatform
		var start := Vector3(shelf.global_position.x, shelf.get_top(), 0.0)
		var jumper := _add_fighter(world, BULL, start, func(frame: int) -> InputFrame:
			var input := InputFrame.new()
			input.jump = frame >= 10 and frame < 28
			if frame >= 13 and frame < 66:
				input.stick.x = direction
			return input)
		await _frames(7)
		_check(jumper.grounded, "Outback: a fighter can land on the shelf with hazards off")
		_near(hazard.log_bridge.global_position.x, 0.0, 0.01, "Outback: the log is centered with hazards off")
		await _frames(80)
		_check(jumper.grounded and jumper.global_position.x * direction > 1.93, "Outback: a fighter can jump to bank %d (%s, grounded: %s)" % [direction, jumper.global_position, jumper.grounded])
		world.free()

	for visit in 2:
		var world := _world(_stage_scene("outback"))
		var hazard := world.stage.hazard as FloodHazard
		var ferry := hazard.log_bridge
		var rider := _add_fighter(world, CAT, Vector3(0.0, ferry.get_top(), 0.0), func(_frame: int) -> InputFrame: return null)
		await _frames(5)
		hazard.visit = visit
		hazard.frame = TimedHazard.wait_before(visit) + TimedHazard.WARNING - 1
		await _frames(1 + FloodHazard.SURGE + FloodHazard.FERRY_OUT)
		var dock := Units.to_meters(FloodHazard.FERRY_REACH) * (1.0 if visit == 0 else -1.0)
		_near(ferry.global_position.x, dock, 0.01, "Outback: the log docks on the indicated bank")
		_near(rider.global_position.x, dock, 0.01, "Outback: the rider arrives with it")
		await _frames(FloodHazard.FLOOD)
		_near(rider.global_position.x, 0.0, 0.01, "Outback: the rider comes back as the river drains")
		_check(rider.grounded, "Outback: the ferry ride kept the rider grounded")
		world.free()


## A gust and slippery ice, foreseen: a body in the air and one sliding on the
## ground end up where [Predict] says.
func _test_predict_wind_and_ice() -> void:
	for launch: Array in [[Vector2(-30, 60), Vector2(1.0, 1.5), Vector2.ZERO], [Vector2(20, 40), Vector2.ZERO, Vector2(-2.0, 2.0)],
			[Vector2(-20, 0), Vector2.ZERO, Vector2(1.5, 0.0)]]:
		var world := _world(_stage_scene("arctic"))
		var hazard := world.stage.hazard as IceHazard
		hazard.visit = 1
		hazard.frame = TimedHazard.wait_before(1) + TimedHazard.WARNING + 40
		var at: Vector2 = launch[0]
		var fighter := _add_fighter(world, CAT, Vector3(at.x, at.y, 0.0) / Units.PER_METER, func(_f: int) -> InputFrame: return null)
		await _frames(2)
		_check(world.stage.wind.x != 0.0 and world.ai_world.stage_model.wind == world.stage.wind, "CPUs feel the gust")
		fighter.velocity_self = launch[1]
		fighter.velocity_knockback = launch[2]
		if at.y > 0.0:
			fighter.grounded = false
			fighter.change_state(AirState.new(fighter))
		else:
			fighter.velocity_knockback.y = 0.0
		var body := Predict.Body.new(CAT.stats, Units.point_to_units(fighter.global_position), launch[1], launch[2])
		body.grounded = fighter.grounded
		var worst := 0.0
		for i in 25:
			if body.grounded:
				Predict.move(body, world.ai_world.stage_model)
			else:
				Predict.air_frame(body, world.ai_world.stage_model)
			await physics_frame
			worst = maxf(worst, absf(Units.to_units(fighter.global_position.x) - body.position.x))
		_check(worst < 0.6, "predicted in the wind from %s (off by %.2f units)" % [at, worst])
		world.free()


## Both snow brakes work independently of hazards. All predictor paths sample
## the surface under their feet as they cross from ice onto packed snow.
func _test_arctic_snow_brakes() -> void:
	for side: float in [-1.0, 1.0]:
		var world := _world(_stage_scene("arctic"))
		world.stage.hazard.enabled = side < 0.0
		var fighter := _add_fighter(world, CAT, Vector3(side * 4.15, 0.0, 0.0), func(_f: int) -> InputFrame: return null)
		await _frames(2)
		var model := world.ai_world.stage_model
		var start := fighter.global_position
		var snow := Vector2(side * 25.0, 0.0)
		_near(model.grip_at(snow), 1.0, 0.001, "CPU: packed snow has normal grip")
		_near(model.grip_at(snow + Vector2(0.0, 14.0)), 0.4, 0.001, "only the deck surface has packed snow")
		_near(fighter.traction(), CAT.stats.traction * 0.4, 0.001, "ice still has low grip")
		fighter.velocity_self.x = -side * 2.1
		var snapshot := FighterSnapshot.new()
		snapshot.capture(fighter, 0, 0, world.fighters)
		var path := PackedVector2Array()
		Predict.trajectory(snapshot, 32, model, path)
		var worst := 0.0
		for i in range(1, path.size()):
			await physics_frame
			worst = maxf(worst, path[i].distance_to(Units.point_to_units(fighter.global_position)))
		_near(worst, 0.0, 0.02, "CPU trajectory brakes on the same frames as the fighter")
		_near(fighter.traction(), CAT.stats.traction, 0.001, "fighter stops on normal-grip snow")
		fighter.spawn(start)
		fighter.velocity_knockback.x = -side * 2.0
		var launch := Predict.Body.new(CAT.stats, Units.point_to_units(start), Vector2.ZERO, fighter.velocity_knockback)
		launch.grounded = true
		worst = 0.0
		for i in 18:
			Predict.move(launch, model)
			await physics_frame
			worst = maxf(worst, absf(launch.velocity_knockback.x - fighter.velocity_knockback.x))
		_near(worst, 0.0, 0.001, "predicted ground launch decays at each surface's grip")
		fighter.spawn(start)
		fighter.velocity_knockback = Vector2.ZERO
		fighter.velocity_self.x = -side * 2.1
		fighter.controller = ScriptedController.new(func(frame: int) -> InputFrame:
			var input := InputFrame.new()
			input.jump = frame == 1
			return input)
		var frames := CAT.stats.jumpsquat_frames + 1
		path = Predict.jump_path(CAT.stats, Units.point_to_units(start), fighter.velocity_self.x, false, 0.0, frames, model)
		worst = 0.0
		for i in range(1, path.size()):
			await physics_frame
			worst = maxf(worst, absf(path[i].x - Units.to_units(fighter.global_position.x)))
		_near(worst, 0.0, 0.02, "jump prediction samples grip through takeoff")
		world.free()


func _test_arctic_ice_jack() -> void:
	await physics_frame
	var simulation := _simulation(CAT, BULL, false, _stage_scene("arctic"))
	var ice := simulation.stage.hazard as IceHazard
	var strike := TimedHazard.wait_before(0) + TimedHazard.WARNING
	ice.load_state([0, 0, strike + IceHazard.HOLE, 0])
	ice.sync_visuals()
	_check(ice.frost.visible and ice.frost_mist.visible and ice.danger_in() < 0 and ice.slab.offset == Vector2.ZERO, "frost warns on the flush, refrozen deck")
	var rider := simulation.fighters[0]
	var shoulder := simulation.fighters[1]
	rider.spawn(Vector3.ZERO)
	shoulder.spawn(Vector3(1.66, 0.0, 0.0))
	for i in IceHazard.JACK_START - IceHazard.HOLE + IceHazard.JACK_LIFT / 2:
		_step(simulation, InputCodec.NEUTRAL, InputCodec.NEUTRAL)
	var rewind := simulation.save_state()
	var partial := ice.slab.offset
	var ferry := ice.floe_left.offset
	for i in IceHazard.JACK_LIFT / 2 + 12:
		_step(simulation, InputCodec.NEUTRAL, InputCodec.NEUTRAL)
	_near(rider.global_position.y, 1.6, 0.015, "the jack raises a fighter onto its high ground")
	_near(shoulder.global_position.y, 0.0, 0.015, "the piston leaves the neighboring fighter on the deck")
	_check(rider.grounded and shoulder.grounded, "the raised plug and shoulder both support a fighter")
	var model := StageModel.new(simulation.stage)
	_near(model.ground_below(Vector2(0.0, 20.0)), IceHazard.JACK_HEIGHT, 0.01, "CPU sees the raised surface")
	_near(ice.slab.visual.position.y, ice.slab.get_top(), 0.001, "plug art rises to its collision surface")
	var at_top := simulation.save_state()
	simulation.load_state(rewind)
	_check(ice.slab.offset == partial and ice.floe_left.offset == ferry, "rollback restores moving Arctic surfaces")
	for i in IceHazard.JACK_LIFT / 2 + 12:
		_step(simulation, InputCodec.NEUTRAL, InputCodec.NEUTRAL)
	_check(simulation.save_state() == at_top, "replaying the ascent restores the riders frame for frame")
	for i in IceHazard.JACK_TOP + IceHazard.JACK_LOWER:
		_step(simulation, InputCodec.NEUTRAL, InputCodec.NEUTRAL)
	ice.sync_visuals()
	_near(rider.global_position.y, 0.0, 0.015, "the rider settles flush with the deck")
	_near(shoulder.global_position.y, 0.0, 0.015, "no fighter is held in the air at the shoulder")
	_check(ice.slab.offset == Vector2.ZERO and not ice.frost.visible and rider.grounded and shoulder.grounded, "the ice jack closes without trapping fighters at its walls")
	simulation.stage.free()


func _test_arctic_floe_ferries() -> void:
	var world := _world(_stage_scene("arctic"))
	var ice := world.stage.hazard as IceHazard
	ice.enabled = false
	ice.load_state([115, 0, TimedHazard.wait_before(0) + TimedHazard.WARNING + IceHazard.JACK_START + 60, 0])
	var west := ice.floe_left
	var east := ice.floe_right
	var inner_west := west.offset
	var inner_east := east.offset
	var ledges := world.ai_world.stage_model.ledge_points.duplicate()
	_check(west.get_rect().end.x >= -95.0 and east.get_rect().position.x <= 95.0, "both ferries dock just beside the fixed main ledges")
	_check(west.get_top() < 0.0 and east.get_top() > 0.0, "west ferry docks low, east ferry docks high")
	var riders: Array[Fighter] = []
	for floe: StagePiece in [west, east]:
		var position := Vector3(floe.get_rect().get_center().x / Units.PER_METER, floe.get_top(), 0.0)
		riders.append(_add_fighter(world, CAT, position, func(_f: int) -> InputFrame: return null))
	await _frames(10)
	var west_relative := Units.to_units(riders[0].global_position.x) - west.get_rect().get_center().x
	var east_relative := Units.to_units(riders[1].global_position.x) - east.get_rect().get_center().x
	ice.sync_visuals()
	_check(west.offset == inner_west and east.offset == inner_east and ice.slab.offset == Vector2.ZERO and not ice.frost.visible, "hazards off keeps the deck flush and both ferries still")
	ice.enabled = true
	ice.reset()
	await _frames(IceHazard.FERRY_TRAVEL + 8)
	var outer_west := west.offset
	await _frames(30)
	_check(outer_west.distance_to(inner_west) > 35.0 and west.offset == outer_west and east.offset == inner_east, "west ferry waits at its outer dock while the east waits inside")
	await _frames(IceHazard.FERRY_TRIP - 30)
	var outer_east := east.offset
	await _frames(30)
	_check(outer_east.distance_to(inner_east) > 35.0 and east.offset == outer_east and west.offset == inner_west, "east ferry docks outside after the west comes home")
	for i in riders.size():
		var floe: StagePiece = [west, east][i]
		var rider := riders[i]
		var feet := Units.point_to_units(rider.global_position)
		_near(feet.x - floe.get_rect().get_center().x, [west_relative, east_relative][i], 0.03, "rider keeps its place on the ferry")
		_near(world.ai_world.stage_model.ground_below(feet), Units.to_units(floe.get_top()), 0.01, "CPU geometry follows the ferry's collision surface")
		_check(rider.grounded and rider.falls == 0 and floe.visual.position.is_equal_approx(Vector3(floe.offset.x, floe.offset.y, 0.0) / Units.PER_METER), "ferry collision, rider and art move together")
	_check(world.ai_world.stage_model.ledge_points == ledges, "main ledges don't move with the ferries")
	world.free()


## CPUs get across gaps: on every stage with several grounds a level 9 reaches
## an opponent who waits on another one, and doesn't fall in on the way.
func _test_cpu_crosses_gaps() -> void:
	for case: Array in [["outback", -5.6, 5.6], ["outback", 5.6, -5.6], ["tokyo", 0.0, 10.5], ["tokyo", 10.5, 0.0], ["tokyo", -10.5, 0.0], ["tokyo", 0.0, -10.5]]:
		var made := 0
		var falls := 0
		for data: FighterData in [CAT, BEAR]:
			for i in 2:
				var world := _world(_stage_scene(case[0]))
				world.stage.hazard.enabled = false
				var model := world.ai_world.stage_model
				var start_y := Units.to_meters(model.ground_at(Units.to_units(case[1])).z)
				var end_y := Units.to_meters(model.ground_at(Units.to_units(case[2])).z)
				_add_cpu(world, BEAR, Vector3(case[2], end_y, 0.0), 3, CpuController.Mode.STAND, i)
				_add_cpu(world, data, Vector3(case[1], start_y, 0.0), 9, CpuController.Mode.FIGHT, 60 + i)
				for frame in 600:
					await physics_frame
					if world.fighters[0].percent > 0.0:
						made += 1
						break
				falls += world.fighters[1].falls
				world.free()
		_check(made == 4 and falls == 0, "%s: from %.1f to %.1f m (%d of 4 arrived, %d fell)" % [case[0], case[1], case[2], made, falls])


func _test_tokyo_crane() -> void:
	var world := _world(_stage_scene("tokyo"))
	var hazard := world.stage.hazard as NeonHazard
	var beam := hazard.beam
	var beam_home := beam.get_top()
	var rider := _add_fighter(world, CAT, Vector3(0.0, beam_home, 0.0), func(_frame: int) -> InputFrame: return null)
	await _frames(NeonHazard.CENTER_PAUSE + NeonHazard.CROSS + NeonHazard.LOWER + 3)
	_near(rider.global_position.x, -Units.to_meters(NeonHazard.DOCK_X), 0.01, "Tokyo: the crane carries the rider to the west dock")
	_near(rider.global_position.y, beam_home - Units.to_meters(NeonHazard.WEST_DROP), 0.01, "Tokyo: the crane lowers over the west alley")
	await _frames(12)
	_near(beam.offset.x, -NeonHazard.DOCK_X, 0.01, "Tokyo: the beam waits at the first dock")
	await _frames(NeonHazard.TRIP)
	_near(rider.global_position.x, Units.to_meters(NeonHazard.DOCK_X), 0.01, "Tokyo: the crane carries the rider to the east dock")
	_near(rider.global_position.y, beam_home - Units.to_meters(NeonHazard.EAST_DROP), 0.01, "Tokyo: the east dock meets the raised roof")
	_check(rider.grounded, "Tokyo: a rider stays grounded through both docks")
	hazard.enabled = false
	hazard.reset()
	await _frames(200)
	_check(beam.offset == Vector2.ZERO, "Tokyo: the crane parks over center with hazards off")
	world.free()


## The Amazon's boa bites whoever stands in its zone, once per visit, and only
## while it strikes. Shields stop it, and it can be switched off.
func _test_boa() -> void:
	# Where the fighter stands, whether it shields, whether the boa is on, and the expected outcome.
	var cases: Array[Array] = [
		[7.0, false, true, "hit"], [6.5, false, true, "hit"], [4.0, false, true, "missed"], [0.0, false, true, "missed"],
		[7.0, true, true, "shielded"], [7.0, false, false, "missed"],
	]
	for case in cases:
		var world := _world(AMAZON)
		var boa := world.stage.hazard as BoaHazard
		boa.enabled = case[2]
		var strike := BoaHazard.wait_before(0) + BoaHazard.WARNING
		boa.frame = strike - 60
		var shields: bool = case[1]
		var fighter := _add_fighter(world, CAT, Vector3(case[0], 0.0, 0.0), func(f: int) -> InputFrame:
			var input := InputFrame.new()
			input.shield = shields and f > 40
			return input)
		var hits: Array[HitInfo] = []
		var hit_at := [-1]
		fighter.hit_taken.connect(func(info: HitInfo) -> void:
			hits.append(info)
			hit_at[0] = boa.strike_frame())
		var highest := 0.0
		for i in 160:
			await physics_frame
			highest = maxf(highest, fighter.global_position.y)
		var outcome := "missed" if hits.is_empty() else "shielded" if hits[0].shielded else "hit"
		var label := "boa on a fighter at %.1f m%s%s" % [case[0], ", shielding" if shields else "", "" if case[2] else ", switched off"]
		_check(outcome == case[3], "%s: %s, not %s" % [label, case[3], outcome])
		_check(hits.size() <= 1, "%s: one hit at most (%d)" % [label, hits.size()])
		if outcome == "hit":
			_check(hit_at[0] >= 0 and hit_at[0] < BoaHazard.STRIKE, "%s: during the strike (%d)" % [label, hit_at[0]])
			_check(fighter.last_hit.attacker_name == "Tree boa", "%s: by name" % label)
			_check(highest > 1.0 and fighter.global_position.x < case[0], "%s: launched up and inward" % label)
		world.free()


## The root is a one-way recovery step, and the original left ledge still works.
func _test_amazon_root_loop() -> void:
	var world := _world(AMAZON)
	world.stage.hazard.enabled = false
	var loop := world.stage.get_node("RootLoop") as SoftPlatform
	var raft := world.stage.get_node("PlatformLeft") as SoftPlatform
	var fighter := _add_fighter(world, CAT, Vector3(-9.18, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input(Vector2(0.35 if f >= 37 and f < 59 else 0.0, 0.0))
		input.jump = f >= 37 and f < 50
		return input)
	await _frames(32)
	_check(loop.carries(fighter), "Amazon: a falling fighter can land on the root below the deck")
	_near(world.ai_world.stage_model.ground_below(Vector2(-92.0, 0.0)), Units.to_units(loop.get_top()), 0.01,
			"Amazon: CPUs see the root as an alternate recovery surface")
	await _frames(80)
	_check(raft.carries(fighter), "Amazon: a single jump reaches the left raft from the root (at %s)" % fighter.global_position)
	world.free()

	world = _world(AMAZON)
	raft = world.stage.get_node("PlatformLeft") as SoftPlatform
	fighter = _add_fighter(world, CAT, Vector3(-8.7, -0.9, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.jump = f == 14
		return input)
	await _frames(10)
	_check(fighter.state is LedgeHangState, "Amazon: the fixed left ledge can still be grabbed above the root")
	await _frames(100)
	_check(raft.carries(fighter), "Amazon: a jump from the left ledge reaches the left raft")
	world.free()


## The towline carries fighters and its art as it moves, and can replay from a warning snapshot.
func _test_amazon_towline() -> void:
	var world := _world(AMAZON)
	var boa := world.stage.hazard as BoaHazard
	var raft := boa.raft
	var left := world.stage.get_node("PlatformLeft") as SoftPlatform
	var art := world.stage.get_node("Set/plat_right") as MeshInstance3D
	var fixed_ledge := world.stage.ledges[-1]
	var ledge_home := fixed_ledge.global_position
	var home := raft.get_rect()
	var rider := _add_fighter(world, CAT, Vector3(3.75, raft.get_top(), 0.0), func(_f: int) -> InputFrame: return null)
	var tip := _add_fighter(world, CAT, Vector3(5.93, raft.get_top(), 0.0), func(_f: int) -> InputFrame: return null)
	boa.frame = TimedHazard.wait_before(0) - 5
	await _frames(50)
	boa.sync_visuals()
	_check(boa.leaves.visible and boa.danger_in() > 0 and raft.offset.x > 0.0, "Amazon: the leaf warning leads the raft out before the bite")
	var saved := boa.save_state()
	var warning_rect := raft.get_rect()
	while boa.strike_frame() < 0:
		await physics_frame
	var out := raft.get_rect()
	var lane := boa.danger_zone()
	_check(out.end.x > lane.position.x and out.end.x < lane.end.x and out.end.x - lane.position.x < out.size.x * 0.25,
			"Amazon: only the outer tip of the raft is in the bite lane")
	_near(art.global_position.x, raft.global_position.x, 0.001, "Amazon: the art follows the raft out")
	await _frames(42)
	_check(tip.percent > 0.0 and rider.percent == 0.0, "Amazon: the exposed tip rider is bitten; the center rider is safe")
	_check(raft.offset.y < 0.0 and raft.carries(rider), "Amazon: the raft carries its rider through the dip of its swing")
	await process_frame
	_near(art.global_position.y, raft.get_top(), 0.001, "Amazon: the art moves vertically with the collision")
	while boa.strike_frame() < 90:
		await physics_frame
	var bridge := raft.get_rect()
	var gap := bridge.position.x - left.get_rect().end.x
	_check(gap > 0.0 and gap < 10.0, "Amazon: the rafts nearly meet after the strike (%.1f units apart)" % gap)
	_check(raft.carries(rider), "Amazon: the safe rider is still on the moving raft")
	_near(rider.global_position.x, raft.global_position.x, 0.01, "Amazon: the safe rider is carried into the bridge")
	_near(art.global_position.x, raft.global_position.x, 0.001, "Amazon: the raft art follows it across the gap")
	_near(world.ai_world.stage_model.ground_below(Vector2(bridge.get_center().x, 30.0)), bridge.end.y, 0.01,
			"Amazon: CPUs see the moving raft at the bridge")
	await _frames(100)
	_check(raft.get_rect() == home and raft.carries(rider), "Amazon: the raft brings its rider back home")
	_check(fixed_ledge.global_position == ledge_home, "Amazon: the fixed right ledge never moves")

	world.set_physics_process(false)
	boa.load_state(saved)
	_check(raft.get_rect() == warning_rect, "Amazon: loading restores the warning pose exactly")
	while boa.strike_frame() < 90:
		boa.step([], 1.0)
	_check(raft.get_rect() == bridge, "Amazon: replay from the warning restores the same bridge pose")
	boa.enabled = false
	boa.step([], 1.0)
	_check(raft.get_rect() == home, "Amazon: disabling hazards sends a displaced raft back home")
	boa.load_state(saved)
	boa.sync_visuals()
	_check(raft.get_rect() == home and not boa.leaves.visible, "Amazon: loading a warning with hazards off stays quiet")
	world.free()


## A swing sends the ball at the other fighter, spares the batter, and replays the same.
func _test_fenway_batting() -> void:
	var world := _world(_stage_scene("fenway"))
	var hazard := world.stage.hazard as FlyBallHazard
	var strike := TimedHazard.wait_before(0) + TimedHazard.WARNING
	hazard.frame = strike - 10
	var hits: Array[String] = []
	var batter := _add_fighter(world, CAT, Vector3(-0.2, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.smash = f == 28
		return input)
	batter.facing = -1
	batter.hit_taken.connect(func(info: HitInfo) -> void: hits.append("batter by " + info.attacker_name))
	var other := _add_fighter(world, CAT, Vector3(-7.4, 0.0, 0.0), func(_f: int) -> InputFrame: return _input())
	other.hit_taken.connect(func(info: HitInfo) -> void: hits.append("other by " + info.attacker_name))
	# The first bounce would hit the one who waits there.
	hazard.struck = 1 << other.player_slot
	var saved := []
	for i in 70:
		await physics_frame
		if hazard.batter > 0:
			saved = hazard.save_state()
			break
	_check(hazard.batter == batter.player_slot and hazard.bat_way == -1, "Fenway: a swing bats the ball the way the fighter faces")
	_check(batter.hitlag_frames > 0, "Fenway: the batter feels it")
	if saved.is_empty():
		world.free()
		return
	await _frames(40)
	_check(hits == (["other by Line drive"] as Array[String]), "Fenway: the line drive hits the other fighter, once, and not the batter (%s)" % [hits])
	world.set_physics_process(false)
	var ends: Array = []
	for run in 2:
		hazard.load_state(saved)
		for i in 30:
			hazard.step([], 1.0)
		ends.append(hazard.save_state() + [hazard.ball_at(hazard.strike_frame())])
	_check(ends[0] == ends[1], "Fenway: rollback replays the line drive")
	for i in 60:
		hazard.step([], 1.0)
	_check(hazard.visit == 1 and hazard.batter == 0 and hazard.danger_in() == -1, "Fenway: afterwards the wall goes back to sleep")
	world.free()


## A ball batted at the top of its bounce comes down on somebody standing across the infield.
func _test_fenway_high_hit() -> void:
	for way: int in [-1, 1]:
		var world := _world(_stage_scene("fenway"))
		var hazard := world.stage.hazard as FlyBallHazard
		var hits: Array[String] = []
		var other := _add_fighter(world, CAT, Vector3(6.8 * way, 0.0, 0.0), func(_f: int) -> InputFrame: return _input())
		other.hit_taken.connect(func(info: HitInfo) -> void: hits.append(info.attacker_name))
		await _frames(3)
		var top := FlyBallHazard.HOP_FRAMES / 2
		var frame := TimedHazard.wait_before(0) + TimedHazard.WARNING + top
		# Batted by player 2, who isn't here.
		hazard.load_state([frame, 0, frame, 0, 2, top, 0, roundi(FlyBallHazard.RADIUS + FlyBallHazard.PEAK), way])
		await _frames(40)
		_check(hits == (["Line drive"] as Array[String]), "Fenway: a high hit comes down on a fighter across the infield (%s)" % [hits])
		world.free()


## The snacks on balloons take their riders along, and stay put with hazards off.
func _test_fenway_snacks() -> void:
	for enabled: bool in [true, false]:
		var world := _world(_stage_scene("fenway"))
		var hazard := world.stage.hazard as FlyBallHazard
		hazard.enabled = enabled
		var rider := _add_fighter(world, CAT, Vector3(-5.2, 2.3, 0.0), func(_f: int) -> InputFrame: return _input())
		await _frames(FlyBallHazard.DRIFT_FRAMES / 2)
		var drift := FlyBallHazard.DRIFT if enabled else 0.0
		_near(hazard.frank.offset.x, drift, 0.05, "Fenway: the hot dog drifts only with hazards on")
		_near(hazard.roll.offset.x, -drift, 0.05, "Fenway: the lobster roll goes the other way")
		_near(rider.global_position.x, -5.2 + Units.to_meters(drift), 0.02, "Fenway: the rider goes along")
		_check(rider.grounded, "Fenway: and stays on the hot dog")
		world.free()


## The training dummy is a CPU in one of Smash's training modes.
func _test_dummy() -> void:
	var world := _world()
	var controller := _add_cpu(world, BEAR, Vector3(2.0, 0.0, 0.0), 3, CpuController.Mode.SHIELD)
	var dummy := world.fighters[0]
	await _frames(10)
	_check(dummy.is_shielding(), "shield dummy holds shield (%s)" % dummy.state.state_name())
	controller.set_mode(CpuController.Mode.JUMP)
	var left_ground := false
	for i in 120:
		await physics_frame
		left_ground = left_ground or not dummy.grounded
	_check(left_ground, "jump dummy jumps")
	world.free()


## Every character can grab, pummel and throw in four directions, with data
## that holds together.
func _test_grab_data(data: FighterData) -> void:
	var moves := data.moveset
	var name := data.display_name
	for slot: StringName in [Moveset.GRAB, Moveset.DASH_GRAB]:
		var move := moves.get_move(slot)
		_check(move != null and move.is_grab(), "%s has a %s with a grab box" % [name, slot])
	for slot: StringName in [Moveset.PUMMEL, Moveset.FORWARD_THROW, Moveset.BACK_THROW, Moveset.UP_THROW, Moveset.DOWN_THROW]:
		var move := moves.get_move(slot)
		_check(move != null and move.hitboxes.size() == 1 and move.hitboxes[0].damage > 0.0 \
				and move.hitboxes[0].start_frame <= move.total_frames, "%s has a %s that hits before it ends" % [name, slot])


## Two fighters facing each other in grab range, on neutral inputs unless given.
func _grab_pair(world: TestWorld, grabber_fn: Callable, victim_fn: Callable = Callable(), grabber_data: FighterData = CAT,
		victim_data: FighterData = CAT, gap: float = 1.0, victim_first: bool = false) -> Array[Fighter]:
	var idle := func(_f: int) -> InputFrame: return _input()
	var fighters: Array[Fighter] = [null, null]
	for i: int in ([1, 0] if victim_first else [0, 1]):
		if i == 0:
			fighters[0] = _add_fighter(world, grabber_data, Vector3(-gap / 2.0, 0.0, 0.0), grabber_fn)
		else:
			fighters[1] = _add_fighter(world, victim_data, Vector3(gap / 2.0, 0.0, 0.0), victim_fn if victim_fn.is_valid() else idle)
	fighters[0].facing = 1
	fighters[1].facing = -1
	return fighters


## Input that presses grab on [param grab_at] and holds [param stick] from [param stick_at] on.
func _grab_script(grab_at: int, stick_at: int = -1, stick := Vector2.ZERO) -> Callable:
	return func(f: int) -> InputFrame:
		var input := _input(stick if stick_at > 0 and f >= stick_at and f < stick_at + 3 else Vector2.ZERO)
		input.grab = f == grab_at
		return input


## Runs until [param fighter] enters a state named [param state], up to
## [param limit] frames. Returns the frames that took, or -1.
func _frames_until(fighter: Fighter, state: StringName, limit: int) -> int:
	for i in limit:
		await physics_frame
		if fighter.state.state_name() == state:
			return i + 1
	return -1


func _test_grab_beats_shield() -> void:
	# Every character grabs every kind of body through its shield, on the grab's first active frame.
	for dir in DirAccess.get_directories_at(ROSTER_DIR):
		var path := ROSTER_DIR + "%s/%s.tres" % [dir, dir]
		if not ResourceLoader.exists(path):
			continue
		var data := load(path) as FighterData
		for grabber_data: FighterData in [CAT, BEAR]:
			var world := _world()
			var holding_shield := func(_f: int) -> InputFrame:
				var input := _input()
				input.shield = true
				return input
			var gap := Units.to_meters(grabber_data.stats.half_width() + data.stats.half_width()) + 0.1
			var pair := _grab_pair(world, _grab_script(10), holding_shield, grabber_data, data, gap)
			await _frames(9)
			_check(pair[1].is_shielding(), "%s is shielding" % data.display_name)
			var startup := grabber_data.moveset.grab.hitboxes[0].start_frame
			var caught := await _frames_until(pair[1], &"Grabbed", 20)
			_check(caught == startup, "%s grabs a shielding %s on frame %d (%d)" % [grabber_data.display_name, data.display_name, startup, caught])
			_check(pair[0].state is GrabHoldState and pair[1].percent == 0.0, "the grab holds %s and deals no damage" % data.display_name)
			world.free()

	# Out of reach, and out of reach only because the target is airborne (half-size grab boxes).
	var world := _world()
	var pair := _grab_pair(world, _grab_script(5), Callable(), CAT, CAT, 2.4)
	_check(await _frames_until(pair[1], &"Grabbed", 40) == -1, "a grab out of range misses")
	world.free()
	for airborne: bool in [false, true]:
		world = _world()
		pair = _grab_pair(world, _grab_script(1), Callable(), CAT, CAT, 1.5)
		if airborne:
			pair[1].global_position.y = 0.35
			pair[1].velocity_self.y = 0.3
			pair[1].grounded = false
			pair[1].change_state(AirState.new(pair[1]))
		var caught := await _frames_until(pair[1], &"Grabbed", 12)
		_check((caught > 0) != airborne, "grab boxes shrink against airborne targets (airborne %s: %d)" % [airborne, caught])
		world.free()


## The ways to grab: shield + attack, out of shield, and from a dash, where the
## stick still held forward doesn't throw. Attack pummels, then a direction throws.
func _test_grab_inputs() -> void:
	var world := _world()
	var pair := _grab_pair(world, func(f: int) -> InputFrame:
		var input := _input()
		input.shield = f >= 3
		input.attack = f == 12
		return input)
	await _frames(12)
	var attack := pair[0].current_attack()
	_check(attack != null and attack.slot == Moveset.GRAB, "attack while shielding grabs (%s)" % pair[0].state.state_name())
	world.free()

	world = _world()
	pair = _grab_pair(world, func(f: int) -> InputFrame:
		var input := _input(Vector2(1.0 if f >= 3 and f < 70 else 0.0, 0.0))
		input.grab = f == 5
		input.attack = f == 40
		if f >= 75 and f < 78:
			input.stick = Vector2(0.0, 1.0)
		return input, Callable(), CAT, CAT, 2.8)
	pair[1].percent = 100.0
	await _frames(5)
	attack = pair[0].current_attack()
	_check(attack != null and attack.slot == Moveset.DASH_GRAB, "grab in a dash is a dash grab (%s)" % pair[0].state.state_name())
	_check(await _frames_until(pair[1], &"Grabbed", 20) > 0, "the dash grab reaches 2.8 m away")
	await _frames(20)
	_check(pair[0].state is GrabHoldState, "the stick held since the dash doesn't throw (%s)" % pair[0].state.state_name())
	var before := pair[1].percent
	_check(await _frames_until(pair[0], &"Pummel", 10) > 0, "attack pummels")
	await _frames(3)
	var pummel := CAT.moveset.pummel.hitboxes[0]
	_near(pair[1].percent - before, pummel.damage * SmashFormulas.FRESHNESS_BONUS * SmashFormulas.ONE_ON_ONE_DAMAGE, 0.01, "pummel damage")
	_check(pair[0].hitlag_frames > 0 and pair[0].hitlag_frames == pair[1].hitlag_frames, "pummels freeze both fighters")
	_check(pair[1].state is GrabbedState, "a pummeled fighter stays held")
	_check(await _frames_until(pair[0], &"Up Throw", 60) > 0, "a new direction throws (%s)" % pair[0].state.state_name())
	world.free()


## Hits beat grabs on the same frame, two grabs parry, and nobody is grabbed
## while lying down, intangible or just released.
func _test_grab_priority() -> void:
	# Cat's jab is active on frame 2, its grab on frame 6: start the jab 4 frames later.
	var world := _world()
	var pair := _grab_pair(world, _grab_script(5), func(f: int) -> InputFrame:
		var input := _input()
		input.attack = f == 5 + CAT.moveset.grab.hitboxes[0].start_frame - CAT.moveset.jab.hitboxes[0].start_frame
		return input)
	await _frames(5 + CAT.moveset.grab.hitboxes[0].start_frame - 1)
	_check(pair[0].percent > 0.0 and not pair[1].state is GrabbedState, "a hit beats a grab on the same frame (%s, %s)" % [
			pair[0].state.state_name(), pair[1].state.state_name()])
	world.free()

	world = _world()
	pair = _grab_pair(world, _grab_script(5), _grab_script(5))
	await _frames(11)
	_check(pair[0].state is GrabReleaseState and pair[1].state is GrabReleaseState, "two grabs on the same frame cancel out")
	for fighter in pair:
		_near(fighter.percent, SmashFormulas.GRAB_PARRY_DAMAGE * SmashFormulas.ONE_ON_ONE_DAMAGE, 0.001, "grab parry damage")
	world.free()

	world = _world()
	pair = _grab_pair(world, _grab_script(30))
	await _frames(2)
	var victim := pair[1]
	_check(victim.can_be_grabbed(), "a standing fighter can be grabbed")
	victim.grab_immune_frames = 5
	_check(not victim.can_be_grabbed(), "a fighter released a moment ago can't be grabbed")
	await _frames(5)
	_check(victim.can_be_grabbed(), "grab immunity runs out")
	victim.intangible_frames = 5
	_check(not victim.can_be_grabbed(), "an intangible fighter can't be grabbed")
	victim.intangible_frames = 0
	victim.change_state(KnockdownState.new(victim))
	_check(not victim.can_be_grabbed(), "a fighter lying down can't be grabbed")
	world.free()


## Each throw releases on its frame with the damage, angle and launch speed its
## data gives through the knockback formula.
func _test_throws() -> void:
	var sticks := {Moveset.FORWARD_THROW: Vector2(1, 0), Moveset.BACK_THROW: Vector2(-1, 0),
			Moveset.UP_THROW: Vector2(0, 1), Moveset.DOWN_THROW: Vector2(0, -1)}
	for data: FighterData in [CAT, BEAR]:
		for slot: StringName in sticks:
			var move := data.moveset.get_move(slot)
			var hitbox := move.hitboxes[0]
			var name := "%s %s" % [data.display_name, slot]
			var world := _world()
			var pair := _grab_pair(world, _grab_script(3, 30, sticks[slot]), Callable(), data, CAT)
			var thrower := pair[0]
			var victim := pair[1]
			victim.percent = 60.0
			await _frames(30)
			var throwing := thrower.state as ThrowState
			_check(throwing != null and throwing.slot == slot, "%s comes out (%s)" % [name, thrower.state.state_name()])
			_check(thrower.is_intangible(), "%s: the thrower is invincible" % name)
			var released := 1
			while victim.state is GrabbedState and released < 100:
				await physics_frame
				released += 1
			_check(released == hitbox.start_frame, "%s releases on frame %d (%d)" % [name, hitbox.start_frame, released])
			_check(not thrower.is_intangible(), "%s: invincibility ends at the release" % name)
			var fresh := SmashFormulas.FRESHNESS_BONUS
			var damage := hitbox.damage * fresh * SmashFormulas.ONE_ON_ONE_DAMAGE
			_near(victim.percent, 60.0 + damage, 0.01, "%s damage" % name)
			var knockback := SmashFormulas.knockback(60.0 + damage,
					hitbox.damage * (1.0 + (fresh - 1.0) * SmashFormulas.STALENESS_KNOCKBACK_SHARE),
					CAT.stats.weight, hitbox.knockback_growth, hitbox.base_knockback)
			var angle := float(hitbox.angle)
			if hitbox.angle == SmashFormulas.SAKURAI_ANGLE:
				angle = SmashFormulas.SAKURAI_AIR_ANGLE
			if hitbox.reverse:
				angle = 180.0 - angle
			_near(victim.last_hit.knockback, knockback, 0.01, "%s knockback" % name)
			var expected := SmashFormulas.launch_velocity(knockback, deg_to_rad(angle))
			_check(victim.velocity_knockback.distance_to(expected) < 0.01, "%s launches at %s (%s)" % [name, expected, victim.velocity_knockback])
			var side := victim.global_position.x - thrower.global_position.x
			_check(side < 0.0 if hitbox.reverse else side > 0.0, "%s releases on the side it launches toward" % name)
			_check(not victim.can_be_grabbed(), "%s: the victim can't be grabbed again right away" % name)
			var left := thrower.state.frames_until_actionable()
			_check(left == move.total_frames - hitbox.start_frame, "%s endlag (%d)" % [name, left])
			await _frames(left + 1)
			_check(thrower.state is IdleState, "%s ends in idle on frame %d (%s)" % [name, move.total_frames + 1, thrower.state.state_name()])
			world.free()


## Holds last 90 + 1.7 frames per percent without mashing; every button press
## takes off 14.4 frames and every new stick direction 8, at a limited rate.
## Both fighters are let go on the same frame and recover together.
func _test_mash_out() -> void:
	# Percent, frames between button presses (0: none), frames between stick
	# directions (0: none), expected hold.
	var cases: Array[Array] = [
		[0.0, 0, 0, 90],
		[50.0, 0, 0, 175],
		[100.0, 6, 0, -1],
		[100.0, 0, 6, -1],
		[100.0, 3, 0, -1],
		[0.0, 3, 0, SmashFormulas.GRAB_MIN_FRAMES],
	]
	var held: Array[int] = []
	for c in cases:
		for victim_first: bool in [false, true]:
			var world := _world()
			var button_every: int = c[1]
			var stick_every: int = c[2]
			var pair := _grab_pair(world, _grab_script(3), func(f: int) -> InputFrame:
				var input := _input()
				if button_every > 0 and f % button_every == 0:
					input.attack = f / button_every % 2 == 0
					input.special = not input.attack
				if stick_every > 0:
					input.stick = Vector2(1.0 if f / stick_every % 2 == 0 else -1.0, 0.0)
				return input if f > 9 else _input(), CAT, CAT, 1.0, victim_first)
			var victim := pair[1]
			victim.percent = c[0]
			_check(await _frames_until(victim, &"Grabbed", 20) > 0, "caught for the mash test")
			var frames := 0
			while victim.state is GrabbedState and frames < 400:
				await physics_frame
				frames += 1
			var label := "hold at %.0f%% (button every %d, stick every %d)" % [c[0], button_every, stick_every]
			# The frame the grab connects is the state's first.
			held.append(frames)
			if c[3] > 0:
				_check(absi(frames - int(c[3])) <= 1, "%s lasts %d frames (%d)" % [label, c[3], frames])
			else:
				var per_input := SmashFormulas.MASH_BUTTON_FRAMES if button_every > 0 else SmashFormulas.MASH_STICK_FRAMES
				var expected := SmashFormulas.grab_frames(c[0]) / (1.0 + per_input / (button_every + stick_every))
				_check(absf(frames - expected) <= button_every + stick_every, "%s lasts about %.0f frames (%d)" % [label, expected, frames])
			_check(pair[0].state is GrabReleaseState and victim.state is GrabReleaseState, "%s: both are let go together" % label)
			_check(victim.grounded, "%s: the victim is back on its feet" % label)
			var lag := pair[0].state.frames_until_actionable()
			_check(lag == victim.state.frames_until_actionable() and lag == SmashFormulas.GRAB_RELEASE_FRAMES - 1,
					"%s: neither recovers first (%d, %d)" % [label, lag, victim.state.frames_until_actionable()])
			world.free()
	for i in range(0, held.size(), 2):
		_check(held[i] == held[i + 1], "a hold lasts the same whichever player is held (%d, %d)" % [held[i], held[i + 1]])


## Ending a grab any other way leaves nobody stuck: a hit on either fighter
## from a third one, a respawn, and a release past the edge.
func _test_grab_interrupted() -> void:
	for hit_victim: bool in [false, true]:
		var world := _world()
		var pair := _grab_pair(world, _grab_script(3))
		await _frames_until(pair[1], &"Grabbed", 20)
		await _frames(10)
		var hit := pair[1] if hit_victim else pair[0]
		var other := pair[0] if hit_victim else pair[1]
		hit.receive_hit(HitInfo.new(), HitboxData.new(), other)
		_check(hit.state is HitstunState and other.state is GrabReleaseState, "hitting the %s ends the grab (%s, %s)" % [
				"victim" if hit_victim else "holder", hit.state.state_name(), other.state.state_name()])
		world.free()

	var world := _world()
	var pair := _grab_pair(world, _grab_script(3))
	await _frames_until(pair[1], &"Grabbed", 20)
	pair[0].spawn(Vector3(-3.0, 0.0, 0.0))
	pair[1].spawn(Vector3(3.0, 0.0, 0.0))
	_check(pair[0].state is IdleState and pair[1].state is IdleState, "a reset ends the grab")
	world.free()

	# Held over the edge: the victim pops off into the air and can still come back.
	world = _world()
	pair = _grab_pair(world, _grab_script(3))
	var edge := Units.to_meters(world.ai_world.stage_model.main_right)
	pair[0].global_position.x = edge - 0.2
	pair[1].global_position.x = edge - 0.1
	await _frames_until(pair[1], &"Grabbed", 20)
	await _frames_until(pair[1], &"GrabRelease", 100)
	_check(not pair[1].grounded and pair[1].velocity_self.y > 0.0, "a victim released past the edge is airborne")
	_check(pair[1].stats.jump_count - pair[1].jumps_used == 1 and not pair[1].air_dodge_used, "and has its jump and air dodge")
	_check(pair[0].grounded, "the holder stays on the stage")
	world.free()


## Mashes random inputs on both fighters for a long time: nothing may break,
## positions stay finite, and fighters keep coming back after KOs.
func _test_random_inputs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var random_input := func(_f: int) -> InputFrame:
		var input := InputFrame.new()
		if rng.randf() < 0.7:
			input.stick = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).limit_length(1.0)
		input.attack = rng.randf() < 0.15
		input.special = rng.randf() < 0.05
		input.jump = rng.randf() < 0.1
		input.shield = rng.randf() < 0.1
		input.grab = rng.randf() < 0.05
		input.smash = rng.randf() < 0.03
		if rng.randf() < 0.03:
			input.cstick = Vector2.from_angle(rng.randf() * TAU)
		return input
	var world := _world()
	var a := _add_fighter(world, CAT, Vector3(-3.0, 0.0, 0.0), random_input)
	var b := _add_fighter(world, BEAR, Vector3(3.0, 0.0, 0.0), random_input)
	var states := {}
	for i in 6000:
		await physics_frame
		for fighter: Fighter in [a, b]:
			states[fighter.state.state_name()] = true
			var p := fighter.global_position
			if not (is_finite(p.x) and is_finite(p.y)):
				_check(false, "position became non-finite")
				world.free()
				return
	_check(a.percent > 0.0 or a.falls > 0, "random fight dealt damage")
	_check(states.size() >= 15, "random fight visited many states (%d: %s)" % [states.size(), ", ".join(states.keys())])
	print("random fight: %d states visited, falls %d/%d" % [states.size(), a.falls, b.falls])
	world.free()

	# The same up close with a lot of grabbing: every hold keeps its two sides in agreement.
	var grabby := func(f: int) -> InputFrame:
		var input: InputFrame = random_input.call(f)
		input.jump = false
		input.special = false
		input.attack = input.attack and rng.randf() < 0.3
		input.grab = rng.randf() < 0.2
		return input
	world = _world()
	a = _add_fighter(world, CAT, Vector3(-0.5, 0.0, 0.0), grabby)
	b = _add_fighter(world, BEAR, Vector3(0.5, 0.0, 0.0), grabby)
	states.clear()
	var mismatched := 0
	for i in 4000:
		await physics_frame
		if i % 200 == 199 and a.grounded and b.grounded and not a.state is HoldingState and not b.state is HoldingState:
			b.global_position = a.global_position + Vector3(1.0 if a.global_position.x < 0.0 else -1.0, 0.0, 0.0)
		for pair: Array in [[a, b], [b, a]]:
			var holding := (pair[0] as Fighter).state as HoldingState
			var held := (pair[1] as Fighter).state as GrabbedState
			states[(pair[0] as Fighter).state.state_name()] = true
			if (holding != null and holding.victim == pair[1]) != (held != null and held.grabber == pair[0]):
				mismatched += 1
	_check(mismatched == 0, "holder and victim always agree (%d mismatches)" % mismatched)
	_check(states.has(&"Grabbed") and states.has(&"Pummel") and states.has(&"GrabRelease"), "random grabbing holds, pummels and releases (%s)" % ", ".join(states.keys()))
	world.free()


#region CPU

## A CPU in STAND mode running one forced plan; returns its fighter.
func _macro_fighter(world: TestWorld, position: Vector3, builder: Callable, data: FighterData = CAT) -> Fighter:
	var cpu := _add_cpu(world, data, position, 9, CpuController.Mode.STAND)
	cpu.params.timing_error = 0.0
	var fighter := world.fighters.back() as Fighter
	cpu.force_plan(builder)
	return fighter


## Runs [param frames] frames and returns every state name visited, in order.
func _visited_states(fighter: Fighter, frames: int) -> PackedStringArray:
	var visited: PackedStringArray = []
	for i in frames:
		await physics_frame
		var name := String(fighter.state.state_name())
		if visited.is_empty() or visited[visited.size() - 1] != name:
			visited.append(name)
	return visited


#region Online play

## Packing keeps what the gameplay thresholds see, and packing twice changes nothing.
## From a room code to a fight, through a new round, a sleeping device, players
## that restarted the game, and leaving. Needs WebRTC (tools/get_webrtc_native.sh).
func _test_online_session() -> void:
	if not RtcLink.is_supported():
		print("Skipped the online session test: the WebRTC extension isn't installed.")
		return
	var worlds: Array[SubViewport] = []
	var pair := SessionPair.new(self, func(device: int) -> FightSimulation:
		for child in worlds[device].get_children():
			child.queue_free()
		var simulation := _simulation(CAT, BEAR)
		simulation.stage.reparent(worlds[device])
		return simulation)
	for i in 2:
		worlds.append(SubViewport.new())
		worlds[i].own_world_3d = true
		root.add_child(worlds[i])
	var host := pair.sessions[0]
	var guest := pair.sessions[1]

	host.stage = 1
	host.hazards = false
	host.rules = MatchRules.new(4, 0)
	var code := host.host_room(3)
	guest.join_room(code.to_lower(), 5)
	_check(await pair.run_until(func() -> bool: return pair.both(OnlineSession.Status.ROOM), 10.0), "a code leads both into the room")
	await pair.run_until(func() -> bool: return false, 0.5)
	_check(pair.rounds == [0, 0] and host.other_character == 5 and guest.other_character == 3, "where they see each other's choices")
	_check(guest.stage == 1 and not guest.hazards and guest.rules.stocks == 4, "and the guest the host's stage and rules")
	host.stage = 2
	guest.choose_character(6)
	_check(await pair.run_until(func() -> bool: return host.other_character == 6 and guest.stage == 2, 5.0), "also when they change")
	host.stage = 1
	guest.request_round(5)
	await pair.run_until(func() -> bool: return false, 0.5)
	_check(pair.rounds == [0, 0] and host.other_wants_round(), "one player who is ready isn't enough")
	host.request_round(3)
	_check(await pair.run_until(func() -> bool: return pair.frames() > 60, 10.0), "the fight starts when both are")
	_check(host.characters == [3, 5] and guest.characters == [3, 5], "both know both characters")
	_check(guest.stage == 1 and not guest.hazards, "the guest plays on the host's stage, without hazards")
	_check(guest.rules.stocks == 4 and guest.rules.minutes == 0, "by the host's rules")
	_check(pair.rounds == [1, 1], "one round started on each device: %s" % str(pair.rounds))

	guest.request_round(7)
	_check(await pair.run_until(func() -> bool: return host.other_wants_round(), 5.0), "the host hears that the guest wants another round")
	await pair.run_until(func() -> bool: return false, 0.5)
	_check(pair.rounds == [1, 1] and guest.wants_round, "which doesn't start by itself")
	host.request_round(3)
	_check(await pair.run_until(func() -> bool: return pair.rounds == [2, 2] and pair.frames() > 30, 5.0), "it starts when the host wants it too")
	_check(host.characters == [3, 7] and guest.characters == [3, 7], "with the guest's new character")
	_check(not host.wants_round and not guest.wants_round and not host.other_wants_round(), "then nobody waits for one")

	host.request_round(1)
	_check(await pair.run_until(func() -> bool: return guest.other_wants_round(), 5.0), "the guest hears that the host wants another round")
	host.withdraw_round()
	_check(await pair.run_until(func() -> bool: return not guest.other_wants_round(), 5.0), "and that it changed its mind")
	guest.request_round(5)
	guest.withdraw_round()
	await pair.run_until(func() -> bool: return false, 0.5)
	_check(not host.other_wants_round(), "the guest can take it back too")
	host.request_round(1)
	await pair.run_until(func() -> bool: return false, 0.5)
	_check(pair.rounds == [2, 2], "one of them isn't enough")
	guest.request_round(7)
	_check(await pair.run_until(func() -> bool: return pair.rounds == [3, 3] and pair.frames() > 30, 5.0), "both are")
	_check(host.characters == [1, 7] and guest.characters == [1, 7], "with the host's new character")

	# A phone sleeps for four seconds.
	var before := pair.frames()
	await pair.run_until(func() -> bool: return false, 4.0, [1])
	_check(host.status == OnlineSession.Status.RECONNECTING, "the host notices the silence")
	_check(await pair.run_until(func() -> bool: return pair.both(OnlineSession.Status.PLAYING) and pair.frames() > before + 60, 10.0), "the fight goes on after it wakes up")
	_check(pair.rounds == [3, 3], "in the same round")

	# The connection breaks for good on one side, as when a phone changes networks.
	before = pair.frames()
	guest._link.close()
	_check(await pair.run_until(func() -> bool: return pair.both(OnlineSession.Status.PLAYING) and pair.frames() > before + 60, 15.0), "a broken connection is replaced")
	_check(pair.rounds == [3, 3], "and the round continues")
	_check(host.rollback.desyncs == 0, "without differences (%d)" % host.rollback.desyncs)

	# The guest's browser drops the page, and it comes back as a new guest.
	guest._link.close()
	guest._link = null
	guest.join_room(code, 2)
	_check(await pair.run_until(func() -> bool: return pair.both(OnlineSession.Status.ROOM), 15.0), "a guest that restarted gets back into the room")
	_check(pair.interruptions == [[OnlineSession.REASON_RESTARTED], []], "and the host hears why the fight is over: %s" % str(pair.interruptions))
	host.request_round(1)
	guest.request_round(2)
	_check(await pair.run_until(func() -> bool: return pair.frames() > 30 and pair.rounds == [4, 4], 10.0), "for another fight: %s" % str(pair.rounds))
	# The same happens to the host.
	host._link.close()
	host._link = null
	_check(host.host_room(6, code) == code, "the host can open the same room again")
	_check(await pair.run_until(func() -> bool: return pair.both(OnlineSession.Status.ROOM), 20.0), "a host that restarted gets its guest back")
	host.request_round(6)
	guest.request_round(2)
	_check(await pair.run_until(func() -> bool: return pair.frames() > 30 and pair.rounds == [5, 5], 10.0), "for another fight: %s" % str(pair.rounds))
	_check(host.characters == [6, 2] and guest.characters == [6, 2], "both know the characters")

	pair.ends = ["-", "-"]
	pair.interruptions[0].clear()
	guest.leave()
	_check(await pair.run_until(func() -> bool: return host.status == OnlineSession.Status.WAITING, 5.0), "when the guest leaves, the room stays open")
	_check(pair.ends == ["-", ""] and pair.interruptions[0] == [OnlineSession.REASON_LEFT] and host.rollback == null, "and the host hears why the fight is over")
	guest.join_room(code, 4)
	_check(await pair.run_until(func() -> bool: return pair.both(OnlineSession.Status.ROOM), 15.0), "somebody else can come")
	# In the room, a phone sleeps for four seconds.
	await pair.run_until(func() -> bool: return false, 4.0, [1])
	_check(host.status == OnlineSession.Status.WAITING, "the host notices that the guest isn't there")
	_check(await pair.run_until(func() -> bool: return pair.both(OnlineSession.Status.ROOM), 20.0), "but they find each other again")
	pair.ends = ["-", "-"]
	host.leave()
	_check(await pair.run_until(func() -> bool: return pair.ends[1] != "-", 5.0), "when the host leaves, the room closes")
	_check(pair.ends == ["", OnlineSession.REASON_CLOSED], "and the guest hears why: %s" % str(pair.ends))

	# Two versions of the game.
	guest.fingerprint = 1
	guest.join_room(host.host_room(0), 0)
	pair.ends = ["-", "-"]
	_check(await pair.run_until(func() -> bool: return not pair.ends.has("-"), 10.0), "different versions don't play")
	_check(pair.ends == [OnlineSession.REASON_VERSION, OnlineSession.REASON_VERSION], "and say so: %s" % str(pair.ends))
	guest.fingerprint = 0
	pair.close()
	for i in 20:
		await physics_frame
	for world in worlds:
		world.free()


## Descriptions as Chromium, Firefox and webrtc-native make them survive being
## turned into a few bytes and back.
func _test_connection_codes() -> void:
	var print_bytes := PackedByteArray(range(100, 132))
	var pairs: PackedStringArray = []
	for byte in print_bytes:
		pairs.append("%02X" % byte)
	var candidates: Array[String] = [
		"candidate:1 1 udp 2113937151 0ac8b42e-6f1f-4d5a-9c57-1c6e6a0c9b11.local 51234 typ host generation 0 ufrag x network-cost 999",
		"candidate:2 1 UDP 1677729535 203.0.113.77 61000 typ srflx raddr 0.0.0.0 rport 0",
		"candidate:3 1 UDP 2122187007 2001:db8::8:800:200c:417a 50001 typ host",
	]
	var skipped: Array[String] = [
		candidates[1],
		"candidate:4 1 tcp 1518280447 192.168.1.5 9 typ host tcptype active",
		"candidate:5 1 udp 2122187007 fe80::1 50001 typ host",
		"candidate:6 1 udp 2122187007 300.1.1.1 50001 typ host",
		"",
	]
	# ICE name and password lengths differ: Chromium, Firefox, webrtc-native.
	for credentials: Array in [["aB3+", "x/9".repeat(8)], ["1a2b3c4d", "0123456789abcdef".repeat(2)], ["Zk4q", "Ab0+/".repeat(4) + "qR"]]:
		var sdp := "v=0\r\no=- 1 2 IN IP4 127.0.0.1\r\ns=-\r\nm=application 9 UDP/DTLS/SCTP webrtc-datachannel\r\na=ice-ufrag:%s\r\na=ice-pwd:%s\r\na=fingerprint:sha-256 %s\r\na=setup:active\r\n" % [
				credentials[0], credentials[1], ":".join(pairs)]
		var info := ConnectionInfo.from_sdp("answer", sdp)
		for line in candidates:
			_check(info.add_candidate(line), "usable candidate: " + line)
		for line in skipped:
			_check(not info.add_candidate(line), "candidate to skip: " + line)
		_check(info.to_bytes().size() < 130, "a description is short (%d bytes)" % info.to_bytes().size())
		var copy := ConnectionInfo.from_bytes(info.to_bytes())
		_check(copy != null, "it can be read")
		if not copy:
			continue
		_check(not copy.is_offer and copy.type_name() == "answer", "keeps the type")
		_check(copy.to_sdp().contains("a=ice-ufrag:%s\r\na=ice-pwd:%s\r\n" % credentials), "keeps the ICE credentials")
		_check(copy.to_sdp().contains(":".join(pairs)) and copy.to_sdp().contains("a=setup:active\r\n"), "keeps the fingerprint and role")
		_check(copy.candidates.size() == 3, "keeps every candidate (%d)" % copy.candidates.size())
		_check(copy.candidate_line(0).contains(" 0ac8b42e-6f1f-4d5a-9c57-1c6e6a0c9b11.local 51234 typ host"), "mDNS name: " + copy.candidate_line(0))
		_check(copy.candidate_line(1).contains(" 203.0.113.77 61000 typ srflx raddr "), "IPv4: " + copy.candidate_line(1))
		_check(copy.candidate_line(2).contains(" 2001:db8:0:0:8:800:200c:417a 50001 typ host"), "IPv6: " + copy.candidate_line(2))
		_check(ConnectionInfo.from_bytes(info.to_bytes().slice(0, -3)) == null, "refuses half of it")
	# Whatever arrives from outside may be refused but must not break.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 300:
		var junk := PackedByteArray([0x10 | (rng.randi() & 15)])
		for j in rng.randi_range(0, 120):
			junk.append(rng.randi() & 0xff)
		var info := ConnectionInfo.from_bytes(junk)
		if info:
			info.to_sdp()
			for j in info.candidates.size():
				info.candidate_line(j)


func _test_room_codes() -> void:
	var code := RoomCode.generate()
	_check(code.length() == RoomCode.LENGTH and RoomCode.is_valid(code), "makes a valid code: " + code)
	_check(RoomCode.generate() != code, "codes differ")
	_check(RoomCode.format("ktmrwp") == "KTM-RWP" and RoomCode.format("kt") == "KT", "formats codes")
	_check(not RoomCode.is_valid("KTM-RW") and not RoomCode.is_valid("KTM-RW1") and not RoomCode.is_valid("KTM-RWPA"), "six letters, no digits")
	_check(RoomCode.find("Join me! The code is ktm-rwp, hurry") == "KTMRWP" and RoomCode.find(" ktm rwp\n") == "KTMRWP", "finds the code in a message")
	var room := RoomCode.new("KTM-RWP")
	var same := RoomCode.new(" ktm rwp")
	var other := RoomCode.new("KTM-RWQ")
	_check(room.topic == same.topic and room.topic != other.topic, "however it's typed, a code is the same room")
	_check(not room.topic.contains("KTM"), "the topic doesn't tell the code")
	for size in [0, 1, 15, 16, 17, 300]:
		var message := PackedByteArray()
		message.resize(size)
		message.fill(7)
		var sealed := room.seal(message)
		_check(same.open(sealed) == message, "opens a sealed message of %d bytes" % size)
		_check(other.open(sealed).is_empty(), "another code can't open it")
		_check(sealed != room.seal(message), "the same message looks different each time")
		for at in [0, 20, sealed.size() - 1]:
			var changed := sealed.duplicate()
			changed[at] ^= 1
			_check(room.open(changed).is_empty(), "refuses a changed message")
		_check(room.open(sealed.slice(0, -1)).is_empty(), "refuses a shortened message")
	_check(room.open(PackedByteArray()).is_empty(), "refuses an empty message")


func _test_game_fingerprint() -> void:
	var roster: Array[FighterData] = [CAT, BEAR]
	var fingerprint := GameFingerprint.of(roster)
	_check(fingerprint == GameFingerprint.of(roster), "the fingerprint is stable")
	var changed := CAT.duplicate() as FighterData
	changed.stats = CAT.stats.duplicate() as FighterStats
	changed.stats.weight += 1.0
	_check(GameFingerprint.of([changed, BEAR]) != fingerprint, "changed stats change it")
	changed.stats = CAT.stats
	changed.moveset = CAT.moveset.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Moveset
	_check(GameFingerprint.of([changed, BEAR]) == fingerprint, "an equal copy doesn't")
	changed.moveset.jab.hitboxes[0].damage += 0.1
	_check(GameFingerprint.of([changed, BEAR]) != fingerprint, "a changed move does")
	var stages := _load_stages()
	_check(GameFingerprint.of(roster, stages) != GameFingerprint.of(roster, [stages[1], stages[0]]), "another stage order does")


func _test_input_codec() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 200:
		var bits := _random_packed(rng)
		_check(InputCodec.pack(InputCodec.unpack(bits)) == bits, "input %06x survives a round trip" % bits)
	_check(InputCodec.pack(InputFrame.new()) & ~(1 << 23) == InputCodec.NEUTRAL, "an empty frame packs to neutral")
	for tilt: Array in [[0.81, true], [0.79, false]]:
		var frame := InputCodec.unpack(InputCodec.pack(_input(Vector2(tilt[0], 0.0))))
		_check((frame.stick.x >= InputTracker.FLICK_TO) == tilt[1], "a packed stick at %.2f stays on its side of the flick threshold" % tilt[0])


## Plausible fighting: held directions, flicks and a fair share of buttons.
func _random_packed(rng: RandomNumberGenerator) -> int:
	var input := InputFrame.new()
	if rng.randf() < 0.75:
		input.stick = Vector2.from_angle(rng.randi_range(0, 15) * TAU / 16.0) * (1.0 if rng.randf() < 0.7 else rng.randf())
	input.attack = rng.randf() < 0.3
	input.special = rng.randf() < 0.08
	input.jump = rng.randf() < 0.15
	input.shield = rng.randf() < 0.2
	input.grab = rng.randf() < 0.15
	input.smash = rng.randf() < 0.05
	input.tap_jump = rng.randf() < 0.5
	if rng.randf() < 0.05:
		input.cstick = Vector2.from_angle(rng.randf() * TAU)
	return InputCodec.pack(input)


## Holds shield most of the time ([param defend]), or mostly grabs and holds on.
## Stands still if [param still], so that holds run out instead of ending in throws.
func _grabby_packed(rng: RandomNumberGenerator, defend: bool, still: bool) -> int:
	var input := InputFrame.new()
	input.tap_jump = false
	input.shield = defend and rng.randf() < 0.9
	input.grab = not defend and rng.randf() < 0.3
	input.attack = not defend and rng.randf() < 0.1
	if not still and rng.randf() < 0.15:
		input.stick.x = 1.0 if rng.randf() < 0.5 else -1.0
	return InputCodec.pack(input)


## A held-for-a-few-frames random input per frame, [param frames] long.
## [param grabby]: 0 for an all-round fight, 1 to grab a lot, 2 to shield a lot.
func _random_inputs(seed: int, frames: int, grabby: int = 0) -> PackedInt32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var inputs := PackedInt32Array()
	while inputs.size() < frames:
		var bits := _random_packed(rng) if grabby == 0 else _grabby_packed(rng, grabby == 2, inputs.size() % 600 < 400)
		for i in rng.randi_range(1, 14):
			inputs.append(bits)
	return inputs


## A two-player simulation driven by [NetController]s, face to face if [param close].
func _simulation(first: FighterData, second: FighterData, close: bool = false,
		stage_scene: PackedScene = STAGE) -> FightSimulation:
	var stage := stage_scene.instantiate() as Stage
	root.add_child(stage)
	var fighters: Array[Fighter] = []
	for data: FighterData in [first, second]:
		var fighter := FIGHTER.instantiate() as Fighter
		fighter.data = data
		fighter.stage = stage
		fighter.player_slot = fighters.size() + 1
		stage.add_child(fighter)
		fighter.spawn(stage.spawn_point(fighters.size()) * (0.15 if close else 1.0))
		fighter.facing = 1 if fighters.is_empty() else -1
		fighter.controller = NetController.new()
		fighters.append(fighter)
	return FightSimulation.new(stage, fighters)


func _step(simulation: FightSimulation, first: int, second: int) -> void:
	(simulation.fighters[0].controller as NetController).packed = first
	(simulation.fighters[1].controller as NetController).packed = second
	simulation.step()


## Lays the second fighter of the first run on the floor, and makes that of the second one skid.
## Whether random inputs ever lead to a missed tech or a skid depends on who is
## in the roster. A carrier picks the other one up now and then.
func _knock_down(simulation: FightSimulation, run: int, frame: int) -> void:
	var fighter := simulation.fighters[1]
	var carrier := simulation.fighters[0]
	if carrier.data == _carrier_data and frame % 150 == 100 and carrier.grounded and carrier.hitlag_frames == 0 \
			and not carrier.state is HoldingState and fighter.can_be_grabbed():
		carrier.catch_fighter(fighter, true)
	if run > 1 or frame < 60 or frame >= 900 or not fighter.grounded or frame % 60 != 0:
		return
	fighter.change_state(KnockdownState.new(fighter) if run == 0 else RunBrakeState.new(fighter, frame % 120 == 0))


## Skips most of the quiet before the stage's hazard, so a short fight meets it.
func _hurry_hazard(simulation: FightSimulation) -> void:
	var hazard := simulation.stage.hazard as TimedHazard
	if hazard:
		hazard.frame = TimedHazard.wait_before(0) - 60


## Plays a fight straight through, and again while constantly guessing wrong
## inputs, going back and correcting them. Every frame has to come out exactly
## the same, or online players would see different fights.
func _test_rollback_restores_everything() -> void:
	var roster := _load_roster()
	var seen: Dictionary[int, bool] = {}
	var stages: Array[PackedScene] = []
	for data in _load_stages():
		stages.append(data.load_scene())
	var shots_seen := 0
	for run in maxi(stages.size(), 8) + 3:
		var first := roster[run * 2 % roster.size()]
		var second := roster[(run * 3 + 1) % roster.size()]
		if run == maxi(stages.size(), 8):
			first = _gadget()
			second = _gadget()
		elif run == maxi(stages.size(), 8) + 1:
			first = _carrier()
			second = _contraption()
		elif run == maxi(stages.size(), 8) + 2:
			first = _oddity()
			second = _oddity()
		var frames := 2400
		var a := _random_inputs(100 + run, frames, 1 if run >= 6 else 0)
		var b := _random_inputs(200 + run, frames, 2 if run >= 6 else 0)
		await physics_frame
		var stage := stages[run % stages.size()]
		var straight := _simulation(first, second, run >= 6, stage)
		_hurry_hazard(straight)
		var expected: Array[Array] = []
		for frame in frames:
			_knock_down(straight, run, frame)
			expected.append(straight.save_state())
			_step(straight, a[frame], b[frame])
		straight.stage.free()

		var rolled := _simulation(first, second, run >= 6, stage)
		_hurry_hazard(rolled)
		var wrong := _random_inputs(300 + run, frames + 16)
		var difference := ""
		for frame in frames:
			_knock_down(rolled, run, frame)
			var state := rolled.save_state()
			if state != expected[frame]:
				difference = "frame %d: %s" % [frame, _first_difference(expected[frame], state)]
				break
			for fighter_state: Array in state.slice(0, 2):
				seen[fighter_state[0]] = true
				shots_seen += 1 if fighter_state[40].size() > 0 else 0
			if frame % 5 == 0:
				for i in 3 + frame % 10:
					_step(rolled, wrong[frame + i], wrong[(frame * 7 + i) % frames])
				# As if it came over the network.
				rolled.load_state(bytes_to_var(var_to_bytes(state)))
			_step(rolled, a[frame], b[frame])
		rolled.stage.free()
		_check(difference.is_empty(), "rollback, %s vs %s: %s" % [first.display_name, second.display_name, difference])
	for kind: String in FighterStateCodec.Kind:
		_check(seen.has(FighterStateCodec.Kind[kind]), "the rollback test went through the %s state" % kind)
	_check(shots_seen > 100, "the rollback test had projectiles in the air (%d frames)" % shots_seen)


## The same through the phases of a match: countdown, time up with a draw,
## sudden death (started in the middle of a hold), and the end.
func _test_rollback_through_a_match() -> void:
	var frames := 1500
	var a := _random_inputs(71, frames)
	var b := _random_inputs(72, frames)
	var wrong := _random_inputs(73, frames + 16)
	var expected: Array[Array] = []
	var difference := ""
	var phases: Dictionary[int, bool] = {}
	await physics_frame
	for replaying: bool in [false, true]:
		var simulation := _simulation(CAT, BEAR, false, AMAZON)
		simulation.begin(MatchRules.new(2, 1))
		for frame in frames:
			if simulation.phase == FightSimulation.Phase.FIGHT and not simulation.sudden_death and simulation.phase_frame == 200:
				simulation.clock = simulation.rules.frames() - 1
				for fighter in simulation.fighters:
					fighter.falls = 1
				simulation.fighters[0].catch_fighter(simulation.fighters[1])
			if simulation.sudden_death and simulation.phase == FightSimulation.Phase.FIGHT and simulation.phase_frame == 30:
				# Skip ahead to the closing blast zone.
				simulation.phase_frame = SmashFormulas.SUDDEN_DEATH_CLOSES_AFTER + 200
			var state := simulation.save_state()
			phases[simulation.phase] = true
			if not replaying:
				expected.append(state)
			elif state != expected[frame]:
				difference = "frame %d: %s" % [frame, _first_difference(expected[frame], state)]
				break
			if replaying and frame % 5 == 0:
				for i in 3 + frame % 10:
					_step(simulation, wrong[frame + i], wrong[(frame * 7 + i) % frames])
				simulation.load_state(bytes_to_var(var_to_bytes(state)))
			_step(simulation, a[frame], b[frame])
		simulation.stage.free()
	_check(difference.is_empty(), "rollback through a match: %s" % difference)
	_check(phases.size() == FightSimulation.Phase.size(), "the match went through every phase: %s" % str(phases.keys()))


## The network sends hazard counters, not collision geometry. Loading them must
## restore platforms, wind and updrafts before any fighter moves again.
func _test_stage_hazard_rollback() -> void:
	for data in _load_stages():
		var stage := data.load_scene().instantiate() as Stage
		root.add_child(stage)
		var hazard := stage.hazard as TimedHazard
		if not hazard:
			stage.free()
			continue
		var pieces: Array[StagePiece] = []
		for body in stage.find_children("*", "StaticBody3D", true, false):
			if body is StagePiece:
				pieces.append(body as StagePiece)
		for visit in 3:
			hazard.visit = visit
			hazard.frame = TimedHazard.wait_before(visit) - TimedHazard.WARNING
			hazard.pose([])
			var differences := 0
			for _at in range(0, TimedHazard.WARNING * 2 + hazard.strike_length(), 19):
				var earlier := hazard.save_state()
				var earlier_pose := _stage_hazard_pose(stage, pieces)
				for i in 19:
					hazard.step([], 1.0)
				var later := hazard.save_state()
				var later_pose := _stage_hazard_pose(stage, pieces)
				hazard.load_state(bytes_to_var(var_to_bytes(earlier)))
				differences += int(_stage_hazard_pose(stage, pieces) != earlier_pose)
				for i in 19:
					hazard.step([], 1.0)
				differences += int(hazard.save_state() != later or _stage_hazard_pose(stage, pieces) != later_pose)
			_check(differences == 0, "%s: hazard visit %d replays with the same pose (%d differences)" % [data.display_name, visit, differences])
		stage.free()


func _stage_hazard_pose(stage: Stage, pieces: Array[StagePiece]) -> Array:
	var pose: Array = [stage.wind, stage.updraft_zone, stage.updraft_speed, stage.updraft_frames]
	for piece in pieces:
		pose.append([piece.get_rect(), piece.global_position, piece.collision_layer])
	return pose


## Two devices with a fight each, in separate physics worlds.
func _online_pair(network: BadNetwork, first: FighterData, second: FighterData, seed: int,
		stage_scene: PackedScene = STAGE) -> OnlinePair:
	var simulations: Array[FightSimulation] = []
	for i in 2:
		var world := SubViewport.new()
		world.own_world_3d = true
		root.add_child(world)
		var simulation := _simulation(first, second, false, stage_scene)
		simulation.stage.reparent(world)
		simulations.append(simulation)
	await physics_frame
	return OnlinePair.new(network, simulations, [_random_inputs(seed, 1500), _random_inputs(seed + 1, 1700)])


func _free_pair(pair: OnlinePair) -> void:
	for session in pair.sessions:
		session.simulation.stage.get_parent().free()
		session.send = Callable()


## Plays over connections from good to terrible: both devices have to see the
## same fight without ever repairing it, at close to full speed.
func _test_online_connections() -> void:
	var roster := _load_roster()
	# Name, one-way latency, jitter, loss, burst loss, lowest acceptable speed.
	var cases: Array[Array] = [
		["Wi-Fi", 15.0, 5.0, 0.0, 0.0, 0.98],
		["4G", 45.0, 30.0, 0.02, 0.3, 0.97],
		["bad mobile", 100.0, 60.0, 0.06, 0.5, 0.95],
		["awful mobile", 160.0, 90.0, 0.12, 0.6, 0.85],
		["satellite", 250.0, 20.0, 0.02, 0.3, 0.6],
	]
	for i in cases.size():
		var case := cases[i]
		var network := BadNetwork.new(i + 1)
		network.latency = case[1]
		network.jitter = case[2]
		network.loss = case[3]
		network.burst = case[4]
		network.duplicates = 0.02
		var pair := await _online_pair(network, roster[i * 2], roster[(i * 5 + 3) % roster.size()], 40 + i * 10,
				AMAZON if i % 2 == 1 else STAGE)
		var frames := 1800
		var disagreed := 0
		for frame in frames:
			pair.run()
			if frame % 10 == 9 and not pair.agree():
				disagreed += 1
		var a := pair.sessions[0]
		var b := pair.sessions[1]
		var speed := float(mini(a.frame, b.frame)) / frames
		print("%s: rtt %d ms, speed %.1f%%, delay %d/%d, rollback avg %.1f max %d, %d frames apart, %.1f kB/s" % [
				case[0], a.rtt, speed * 100.0, a.input_delay, b.input_delay,
				float(pair.replayed[0]) / maxi(a.rollbacks, 1), pair.longest[0], absi(a.frame - b.frame),
				network.bytes_sent / 2.0 / (frames / 60.0) / 1000.0])
		_check(disagreed == 0, "%s: both devices see the same fight (%d disagreements)" % [case[0], disagreed])
		_check(a.desyncs == 0, "%s: nothing to repair (%d)" % [case[0], a.desyncs])
		_check(speed >= case[5], "%s: runs at %.0f%% speed or more (%.1f%%)" % [case[0], case[5] * 100.0, speed * 100.0])
		_check(absi(a.frame - b.frame) <= 4, "%s: the devices stay together (%d frames apart)" % [case[0], absi(a.frame - b.frame)])
		_free_pair(pair)


## A cut connection or a sleeping device pauses the fight on both, and it goes
## on where it was.
func _test_online_interruptions() -> void:
	var network := BadNetwork.new(9)
	network.loss = 0.05
	var pair := await _online_pair(network, CAT, BEAR, 900)
	for i in 600:
		pair.run()
	network.cut = true
	for i in 300:
		pair.run()
	_check(pair.sessions[0].stalled and pair.sessions[1].stalled, "a cut connection pauses the fight")
	var paused := pair.sessions[0].frame
	network.cut = false
	for i in 300:
		pair.run()
	_check(pair.sessions[0].frame > paused + 250, "the fight goes on after the cut (%d frames)" % (pair.sessions[0].frame - paused))
	_check(pair.agree(), "both devices agree after the cut")

	paused = pair.sessions[0].frame
	for i in 600:
		pair.run([0])
	_check(pair.sessions[0].frame <= paused + RollbackSession.MAX_PREDICTION + RollbackSession.MAX_DELAY + 4,
			"the fight waits for a sleeping device (%d frames ahead)" % (pair.sessions[0].frame - paused))
	for i in 300:
		pair.run()
	_check(absi(pair.sessions[0].frame - pair.sessions[1].frame) <= 4 and pair.agree(), "a device that wakes up catches up")
	_check(pair.sessions[0].desyncs == 0, "interruptions don't desync")
	_free_pair(pair)


## If the guest's copy differs, the host's state replaces it, even on a lossy connection.
func _test_online_repairs_desync() -> void:
	var network := BadNetwork.new(11)
	network.latency = 80.0
	network.loss = 0.2
	var pair := await _online_pair(network, CAT, HORSE, 950)
	for i in 300:
		pair.run()
	for round in 3:
		# In its history too, or its next rollback would undo the difference.
		var guest := pair.sessions[1]
		guest.simulation.fighters[0].percent += 40.0
		for age in RollbackSession.HISTORY:
			guest.snapshot(guest.frame + age)[0][14] += 40.0
		var frames := 0
		pair.run()
		while frames < 200 and (frames < 40 or not pair.agree()):
			pair.run()
			frames += 1
		_check(pair.agree(), "the host repairs a different copy (round %d, after %d frames)" % [round + 1, frames])
	_check(pair.sessions[0].desyncs >= 3, "the host noticed (%d)" % pair.sessions[0].desyncs)
	_check(pair.sessions[1].desyncs == 0, "the guest never sends its state")
	_free_pair(pair)


func _first_difference(expected: Array, actual: Array) -> String:
	if expected[2] != actual[2]:
		return "the hazard is %s, not %s" % [actual[2], expected[2]]
	if expected[3] != actual[3]:
		return "the match is at %s, not %s" % [actual[3], expected[3]]
	for i in 2:
		for j in (expected[i] as Array).size():
			if expected[i][j] != actual[i][j]:
				return "P%d field %d is %s, not %s (state %s)" % [i + 1, j, actual[i][j], expected[i][j],
						FighterStateCodec.Kind.find_key(expected[i][0])]
	return "same"

#endregion


#region Match rules

## Steps [param simulation] until it reaches [param phase]. Returns the frames that took, or -1.
func _until_phase(simulation: FightSimulation, phase: FightSimulation.Phase, frames: int) -> int:
	for i in frames:
		if simulation.phase == phase:
			return i
		_step(simulation, InputCodec.NEUTRAL, InputCodec.NEUTRAL)
	return -1


## Puts fighter [param index] far below the stage, so that it falls out on the next frame.
func _drop_out(simulation: FightSimulation, index: int) -> void:
	simulation.fighters[index].change_state(AirState.new(simulation.fighters[index]))
	simulation.fighters[index].global_position = Vector3(0.0, -400.0, 0.0)


func _test_match_countdown() -> void:
	var simulation := _simulation(CAT, BEAR)
	await physics_frame
	simulation.begin(MatchRules.new(3, 7))
	var right := InputFrame.new()
	right.stick = Vector2(1.0, 0.0)
	var held := InputCodec.pack(right)
	var from := simulation.fighters[0].global_position.x
	for i in FightSimulation.COUNTDOWN_FRAMES:
		_step(simulation, held, held)
	_check(simulation.phase == FightSimulation.Phase.COUNTDOWN and simulation.countdown_left() == 0, "the countdown lasts %d frames" % FightSimulation.COUNTDOWN_FRAMES)
	_check(simulation.fighters[0].global_position.x == from and simulation.clock == 0, "nobody moves and no time passes during the countdown")
	_check(simulation.time_left() == 7 * 60 * 60, "the clock shows seven minutes")
	for i in 20:
		_step(simulation, held, held)
	_check(simulation.phase == FightSimulation.Phase.FIGHT and simulation.fighters[0].global_position.x > from, "then the fight is on")
	_check(simulation.time_left() < 7 * 60 * 60, "and the clock runs")
	simulation.begin(MatchRules.endless())
	_check(simulation.phase == FightSimulation.Phase.FIGHT and simulation.time_left() == -1 and simulation.stocks_left(0) == -1,
			"training has no countdown, clock or stocks")
	simulation.stage.free()


func _test_match_stocks() -> void:
	var simulation := _simulation(CAT, BEAR)
	await physics_frame
	simulation.begin(MatchRules.new(2, 0))
	_check(_until_phase(simulation, FightSimulation.Phase.FIGHT, 400) > 0 and simulation.time_left() == -1, "a fight without a clock")
	_drop_out(simulation, 1)
	_step(simulation, 0, 0)
	_check(simulation.stocks_left(0) == 2 and simulation.stocks_left(1) == 1 and not simulation.is_over(), "a fall costs a stock")
	for i in KOState.RESPAWN_DELAY + 5:
		_step(simulation, 0, 0)
	_check(simulation.fighters[1].state is RespawnState, "whoever has stocks left comes back")
	_drop_out(simulation, 1)
	_step(simulation, 0, 0)
	_check(simulation.is_over() and simulation.winner == 0 and simulation.stocks_left(1) == 0, "the last stock ends the fight")
	_drop_out(simulation, 0)
	for i in 200:
		_step(simulation, 0, 0)
	_check(simulation.fighters[1].state is KOState, "whoever is out stays out")
	_check(simulation.fighters[0].falls == 0 and simulation.winner == 0, "falling after the end doesn't count")

	# Out of stocks at the same moment: sudden death.
	simulation.begin(MatchRules.new(1, 0))
	_check(simulation.winner == -1 and simulation.fighters[1].falls == 0 and simulation.fighters[1].state is IdleState, "a new fight starts from nothing")
	_until_phase(simulation, FightSimulation.Phase.FIGHT, 400)
	_drop_out(simulation, 0)
	_drop_out(simulation, 1)
	_step(simulation, 0, 0)
	_check(simulation.phase == FightSimulation.Phase.BREAK and simulation.winner == -1, "both out at once is a draw")
	_check(_until_phase(simulation, FightSimulation.Phase.COUNTDOWN, 400) > 0 and simulation.sudden_death, "which leads to sudden death")
	_check(_until_phase(simulation, FightSimulation.Phase.FIGHT, 400) > 0, "after a short countdown")
	for fighter in simulation.fighters:
		_check(fighter.percent == 300.0 and fighter.state is IdleState, "%s starts it at 300%% (%s)" % [fighter.data.display_name, fighter.state.state_name()])
	_check(simulation.stocks_left(0) == 1 and simulation.stocks_left(1) == 1, "with one stock each")
	_drop_out(simulation, 0)
	_step(simulation, 0, 0)
	_check(simulation.is_over() and simulation.winner == 1, "one fall decides it")
	simulation.stage.free()


func _test_match_clock() -> void:
	var simulation := _simulation(CAT, BEAR)
	await physics_frame
	simulation.begin(MatchRules.new(3, 1))
	_until_phase(simulation, FightSimulation.Phase.FIGHT, 400)
	_drop_out(simulation, 0)
	var frames := _until_phase(simulation, FightSimulation.Phase.OVER, 4000)
	_check(frames >= 3599 and frames <= 3600, "a minute has 3600 frames (%d)" % frames)
	_check(simulation.winner == 1 and simulation.time_left() == 0, "when time is up, the fewest falls win")

	# No stocks, only the clock.
	simulation.begin(MatchRules.new(0, 1))
	_until_phase(simulation, FightSimulation.Phase.FIGHT, 400)
	for i in 3:
		_drop_out(simulation, 1)
		for j in 90:
			_step(simulation, 0, 0)
	_check(not simulation.is_over() and simulation.stocks_left(1) == -1, "without stocks falls don't end the fight")
	_until_phase(simulation, FightSimulation.Phase.OVER, 4000)
	_check(simulation.winner == 0, "but they decide it")

	# A draw, and nobody does anything in sudden death.
	simulation.begin(MatchRules.new(3, 1))
	var zone := simulation.stage.blast_zone
	_until_phase(simulation, FightSimulation.Phase.BREAK, 4000)
	_until_phase(simulation, FightSimulation.Phase.COUNTDOWN, 400)
	_until_phase(simulation, FightSimulation.Phase.FIGHT, 400)
	for i in SmashFormulas.SUDDEN_DEATH_CLOSES_AFTER:
		_step(simulation, 0, 0)
	_check(simulation.stage.blast_zone == zone, "the blast zone waits")
	for i in SmashFormulas.SUDDEN_DEATH_CLOSING + 10:
		_step(simulation, 0, 0)
	_check(simulation.stage.blast_zone.is_equal_approx(simulation.stage.inner_zone()) and simulation.stage.blast_zone.size.x < zone.size.x,
			"then closes in on the stage")
	var model := StageModel.new(simulation.stage)
	model.refresh()
	_check(is_equal_approx(model.blast_zone.size.x, simulation.stage.blast_zone.size.x * Units.PER_METER), "and CPUs know")
	_check(simulation.phase == FightSimulation.Phase.FIGHT, "without knocking out anyone who stays on it")
	simulation.begin(MatchRules.new(3, 1))
	_check(simulation.stage.blast_zone == zone, "the next fight has the whole blast zone again")
	simulation.stage.free()


## What the results screen shows comes from the simulation.
func _test_match_totals() -> void:
	var simulation := _simulation(CAT, BEAR, true)
	await physics_frame
	simulation.begin(MatchRules.new(3, 7))
	_until_phase(simulation, FightSimulation.Phase.FIGHT, 400)
	var attacker := simulation.fighters[0]
	var victim := simulation.fighters[1]
	victim.global_position = attacker.global_position + Vector3(1.2, 0.0, 0.0)
	var jab := InputFrame.new()
	jab.attack = true
	for i in 40:
		_step(simulation, InputCodec.pack(jab) if i < 3 else InputCodec.NEUTRAL, InputCodec.NEUTRAL)
	_check(victim.percent > 0.0 and is_equal_approx(attacker.damage_dealt(), victim.percent), "damage is credited (%.2f of %.2f)" % [attacker.damage_dealt(), victim.percent])
	_check(attacker.best_move() == attacker.moveset.jab and victim.best_move() == null, "to the move that did it")
	for i in 16:
		_check(MatchRules.from_byte(MatchRules.new(i % 10, (i * 7) % 10).to_byte()).summary() == MatchRules.new(i % 10, (i * 7) % 10).summary(), "rules survive the network")
	var slots: Dictionary[StringName, bool] = {}
	for slot in Moveset.SLOTS:
		slots[slot] = true
		_check(slot in attacker.moveset, "the moveset has a slot %s" % slot)
	_check(slots.size() == Moveset.SLOTS.size(), "every slot is listed once")
	simulation.stage.free()

#endregion


## The CPU sees its opponent [member CpuDifficulty.Params.reaction_frames] late
## (or later, with jitter), and at level 1 (no extrapolation) exactly where it was.
func _test_cpu_perception_delay() -> void:
	var world := _world()
	var mover := _add_fighter(world, CAT, Vector3(-3.0, 0.0, 0.0), func(f: int) -> InputFrame:
		return _input(Vector2(1.0 if f >= 30 and f < 70 else 0.0, 0.0)))
	var cpu := _add_cpu(world, BEAR, Vector3(5.0, 0.0, 0.0), 1, CpuController.Mode.STAND)
	var history: Array[Vector2] = []
	var reaction := cpu.params.reaction_frames
	var too_fresh := 0
	var wrong_position := 0
	var max_delay := 0
	for i in 150:
		await physics_frame
		history.append(Units.point_to_units(mover.global_position))
		if i < reaction + 5:
			continue
		if cpu.reaction_delay < reaction:
			too_fresh += 1
		max_delay = maxi(max_delay, cpu.reaction_delay)
		# At poll time the world had i captures; the view is reaction_delay older.
		var seen_index := i - 1 - cpu.reaction_delay
		if seen_index >= 0 and cpu.target.position.distance_to(history[seen_index]) > 0.01:
			wrong_position += 1
	_check(too_fresh == 0, "CPU never sees the opponent sooner than its reaction time (%d too fresh)" % too_fresh)
	_check(max_delay <= reaction + cpu.params.reaction_jitter, "reaction delay stays within reaction + jitter (max %d)" % max_delay)
	_check(wrong_position == 0, "level 1 sees the opponent exactly where it was (%d mismatches)" % wrong_position)
	world.free()


func _test_cpu_walks_toward_opponent() -> void:
	var world := _world()
	var target := _add_fighter(world, CAT, Vector3(-4.5, 0.0, 0.0), func(_f: int) -> InputFrame: return _input())
	_add_cpu(world, BEAR, Vector3(4.5, 0.0, 0.0), 5)
	var cpu_fighter := world.fighters[1]
	var start := absf(cpu_fighter.global_position.x - target.global_position.x)
	await _frames(150)
	var gap := absf(cpu_fighter.global_position.x - target.global_position.x)
	_check(gap < start - 1.5 or target.percent > 0.0, "a CPU moves toward its opponent (%.1f m -> %.1f m)" % [start, gap])
	world.free()


## Each InputPlan macro reaches the fighter state it's for, including the
## input gotchas: walking never dashes, tilts aren't smashes, a short-hop up
## air isn't a jump-cancelled up smash, a released fast fall still grabs the
## ledge, and a single tech press only techs inside the window.
func _test_cpu_macros() -> void:
	var stats := CAT.stats
	var world := _world()
	var fighter := _macro_fighter(world, Vector3.ZERO, func(p: InputPlan) -> void: p.walk(1, 30))
	var visited := await _visited_states(fighter, 25)
	_check(visited.has("Walk") and not visited.has("Dash") and not visited.has("Run"), "walk macro walks (%s)" % ", ".join(visited))
	world.free()

	world = _world()
	fighter = _macro_fighter(world, Vector3(-3.0, 0.0, 0.0), func(p: InputPlan) -> void: p.dash(1, 20))
	await _frames(2)
	_check(fighter.state is DashState, "dash macro dashes on its second frame (%s)" % fighter.state.state_name())
	await _frames(stats.dash_frames + 4)
	_check(fighter.state is RunState, "held dash turns into a run (%s)" % fighter.state.state_name())
	world.free()

	for full: bool in [true, false]:
		world = _world()
		fighter = _macro_fighter(world, Vector3.ZERO, func(p: InputPlan) -> void:
			if full:
				p.full_hop()
			else:
				p.short_hop())
		await _frames(1)
		var ground := _feet_units(fighter)
		var peak := ground
		for i in 100:
			await physics_frame
			peak = maxf(peak, _feet_units(fighter))
		var height := stats.full_hop_height if full else stats.short_hop_height
		_near(peak - ground, height, 1.0, "%s macro height" % ("full hop" if full else "short hop"))
		world.free()

	for slot: StringName in [Moveset.UP_AIR, Moveset.FORWARD_AIR, Moveset.BACK_AIR, Moveset.NEUTRAL_AIR, Moveset.DOWN_AIR]:
		world = _world()
		fighter = _macro_fighter(world, Vector3.ZERO, func(p: InputPlan) -> void: p.short_hop_aerial(slot, 1))
		var used := &""
		var peak := 0.0
		var ground := _feet_units(fighter)
		for i in 40:
			await physics_frame
			peak = maxf(peak, _feet_units(fighter) - ground)
			var attack := fighter.current_attack()
			if attack and used == &"":
				used = attack.slot
				_check(not fighter.grounded, "short-hop %s comes out in the air" % slot)
		_check(used == slot, "short-hop aerial macro does %s (got %s)" % [slot, used])
		# The aerial's first frame skips gravity, so it peaks a little above a plain short hop.
		_check(peak < (stats.short_hop_height + stats.full_hop_height) * 0.5, "short-hop %s is a short hop (%.1f)" % [slot, peak])
		world.free()

	for slot: StringName in [Moveset.FORWARD_TILT, Moveset.UP_TILT, Moveset.DOWN_TILT, Moveset.JAB]:
		world = _world()
		fighter = _macro_fighter(world, Vector3.ZERO, func(p: InputPlan) -> void: p.tilt(slot, 1))
		await _frames(2)
		var attack := fighter.current_attack()
		_check(attack != null and attack.slot == slot, "tilt macro does %s (got %s)" % [slot, attack.slot if attack else &"none"])
		world.free()

	for slot: StringName in [Moveset.FORWARD_SMASH, Moveset.UP_SMASH, Moveset.DOWN_SMASH]:
		world = _world()
		var charge_frame := CAT.moveset.get_move(slot).charge_frame
		fighter = _macro_fighter(world, Vector3.ZERO, func(p: InputPlan) -> void: p.smash_attack(slot, -1, 20, charge_frame))
		await _frames(1)
		var attack := fighter.current_attack()
		_check(attack != null and attack.slot == slot, "smash macro does %s" % slot)
		await _frames(charge_frame + 5)
		_check(attack != null and attack.is_charging(), "smash macro charges %s" % slot)
		_check(slot != Moveset.FORWARD_SMASH or fighter.facing == -1, "forward smash macro turns to its direction")
		world.free()

	# Fast fall, released in time: still grabs the ledge.
	world = _world()
	fighter = _macro_fighter(world, Vector3(9.3, 1.0, 0.0), func(p: InputPlan) -> void:
		p.wait_until(InputPlan.Until.FALLING, 30)
		p.fast_fall())
	var fast := false
	for i in 40:
		await physics_frame
		fast = fast or fighter.fast_falling
		if fighter.state is LedgeHangState:
			break
	_check(fast, "fast fall macro fast falls")
	_check(fighter.state is LedgeHangState, "released fast fall still grabs the ledge (%s)" % fighter.state.state_name())
	var cpu := fighter.controller as CpuController
	for option: Array in [["climb", "LedgeClimb"], ["roll", "LedgeRoll"], ["jump", "LedgeJump"], ["drop", "Air"]]:
		var w := _world()
		var hanger := _macro_fighter(w, Vector3(8.7, -0.9, 0.0), func(p: InputPlan) -> void: p.wait(10))
		await _frames(10)
		var kind: String = option[0]
		(hanger.controller as CpuController).force_plan(func(p: InputPlan) -> void: _option_macro(p, kind))
		var states := await _visited_states(hanger, 12)
		_check(states.has(option[1]), "ledge %s macro (%s)" % [kind, ", ".join(states)])
		w.free()
	world.free()

	# Drop through a soft platform, double jump.
	world = _world()
	fighter = _macro_fighter(world, Vector3(-3.75, 2.75, 0.0), func(p: InputPlan) -> void:
		p.wait(5)
		p.drop_through())
	await _frames(20)
	_check(fighter.global_position.y < 2.4, "drop-through macro falls through the platform (y %.2f)" % fighter.global_position.y)
	world.free()
	world = _world()
	fighter = _macro_fighter(world, Vector3(0.0, 3.0, 0.0), func(p: InputPlan) -> void:
		p.wait(3)
		p.double_jump(0.0))
	await _frames(2)
	var jumps_before := fighter.jumps_used
	await _frames(6)
	_check(fighter.jumps_used == jumps_before + 1 and fighter.velocity_self.y > 0.0, "double jump macro jumps (%d)" % fighter.jumps_used)
	world.free()

	# Specials, aerials, air dodge.
	world = _world()
	fighter = _macro_fighter(world, Vector3(0.0, 3.0, 0.0), func(p: InputPlan) -> void:
		p.wait(2)
		p.special(Vector2(0.0, 1.0), 0.0, 10))
	await _frames(4)
	_check(fighter.current_attack() != null and fighter.current_attack().slot == Moveset.UP_SPECIAL, "up special macro")
	world.free()
	world = _world()
	fighter = _macro_fighter(world, Vector3(0.0, 3.0, 0.0), func(p: InputPlan) -> void:
		p.wait(2)
		p.aerial(Moveset.BACK_AIR, 1))
	await _frames(4)
	_check(fighter.current_attack() != null and fighter.current_attack().slot == Moveset.BACK_AIR, "aerial macro")
	world.free()
	world = _world()
	fighter = _macro_fighter(world, Vector3(0.0, 3.0, 0.0), func(p: InputPlan) -> void:
		p.wait(2)
		p.air_dodge(Vector2(1.0, 0.0)))
	await _frames(4)
	_check(fighter.state is AirDodgeState, "air dodge macro (%s)" % fighter.state.state_name())
	world.free()

	# Shield, rolls, spot dodge.
	for option: Array in [["shield", "Shield"], ["ground roll", "ForwardRoll"], ["back roll", "BackRoll"], ["spot dodge", "SpotDodge"]]:
		world = _world()
		var kind: String = option[0]
		fighter = _macro_fighter(world, Vector3.ZERO, func(p: InputPlan) -> void: _option_macro(p, kind))
		fighter.facing = 1
		var states := await _visited_states(fighter, 10)
		_check(states.has(option[1]), "%s macro (%s)" % [kind, ", ".join(states)])
		world.free()

	await _test_tech_macro()


static func _option_macro(p: InputPlan, kind: String) -> void:
	match kind:
		"climb":
			p.ledge_climb(-1)
		"roll":
			p.ledge_roll()
		"jump":
			p.ledge_jump(-1)
		"drop":
			p.ledge_drop(1)
		"shield":
			p.shield(20)
		"ground roll":
			p.roll(1)
		"back roll":
			p.roll(-1)
		"spot dodge":
			p.spot_dodge()


## A single shield press inside the tech window techs; one pressed 12+ frames
## before landing misses.
func _test_tech_macro() -> void:
	var landing := -1
	for press_before: int in [-1, 5, 13]:
		var world := _world()
		var fighter := _macro_fighter(world, Vector3(0.0, 2.0, 0.0), func(p: InputPlan) -> void: p.wait(1))
		await _frames(1)
		fighter.change_state(HitstunState.new(fighter, 35, true))
		fighter.velocity_knockback = Vector2(0.0, -1.0)
		var cpu := fighter.controller as CpuController
		if press_before >= 0:
			cpu.force_plan(func(p: InputPlan) -> void: p.tech(maxi(landing - press_before - 1, 0), 0.0))
		else:
			cpu.force_plan(func(p: InputPlan) -> void: p.wait(60))
		var states: PackedStringArray = []
		for i in 60:
			await physics_frame
			if landing < 0 and fighter.grounded:
				landing = i + 1
			var name := String(fighter.state.state_name())
			if states.is_empty() or states[states.size() - 1] != name:
				states.append(name)
		if press_before == 5:
			_check(states.has("Tech"), "a tech press 5 frames before landing techs (%s)" % ", ".join(states))
		elif press_before == 13:
			_check(not states.has("Tech") and states.has("Knockdown"), "a tech press 13 frames early misses (%s)" % ", ".join(states))
		world.free()


## Move profiles match the hand-checked moveset data.
func _test_move_profiles() -> void:
	var cat := MoveBook.of(CAT.moveset)
	var fsmash := cat.get_profile(Moveset.FORWARD_SMASH)
	_check(fsmash.startup == 15 and fsmash.active_end == 16, "Cat forward smash is active on frames 15-16 (%d-%d)" % [fsmash.startup, fsmash.active_end])
	_near(fsmash.reach.end.x, 15.0, 0.01, "Cat forward smash reaches x = 15")
	_check(fsmash.is_smash and fsmash.chargeable and fsmash.category == MoveProfile.Category.SMASH, "forward smash is a chargeable smash")
	_check(fsmash.shield_advantage < -cat.fastest_startup - 10, "forward smash is unsafe on shield (%d)" % fsmash.shield_advantage)
	var jab := cat.get_profile(Moveset.JAB)
	_check(jab.startup == 2 and cat.fastest_startup == 2, "Cat's fastest move is the frame-2 jab")
	var dash := cat.dash_attack
	_check(dash.displacement[12] .x > 15.0, "dash attack carries the fighter forward (%.1f)" % dash.displacement[12].x)
	var up_special := cat.up_special
	_check(up_special.ends_in_helpless and up_special.ledge_grab_frame == 10, "Cat up special ends helpless and grabs ledges from frame 10")
	var bear := MoveBook.of(BEAR.moveset)
	_check(bear.get_profile(Moveset.FORWARD_SMASH).startup == 19, "Bear forward smash starts on frame 19")
	_check(MoveBook.of(CAT.moveset) == cat, "move books are cached per moveset")
	var reach := RecoveryPlanner.special_reach(BEAR.moveset.up_special, BEAR.stats)
	_check(reach.y > 25.0 and reach.x > 30.0, "Bear's up special rises and steers far (%.0f, %.0f)" % [reach.x, reach.y])


## Predict follows a launched fighter to within a unit after 20 frames.
func _test_predict_trajectory() -> void:
	var world := _world()
	var fighter := _add_fighter(world, CAT, Vector3(-2.0, 3.0, 0.0), func(_f: int) -> InputFrame: return _input())
	await _frames(2)
	fighter.change_state(HitstunState.new(fighter, 40, true))
	fighter.velocity_knockback = Vector2(2.2, 1.6)
	fighter.velocity_self = Vector2.ZERO
	var snapshot := FighterSnapshot.new()
	snapshot.capture(fighter, 0, 0, world.fighters)
	var path := PackedVector2Array()
	Predict.trajectory(snapshot, 20, world.ai_world.stage_model, path)
	await _frames(20)
	var actual := Units.point_to_units(fighter.global_position)
	_check(path[20].distance_to(actual) <= 1.0, "predicted launch position after 20 frames is within 1 unit (off by %.2f)" % path[20].distance_to(actual))

	# Falling, landing on the stage.
	var body := Predict.Body.new(CAT.stats, Vector2(0.0, 30.0))
	var land := Predict.frames_to_land(body, world.ai_world.stage_model, 120)
	fighter.change_state(AirState.new(fighter))
	fighter.global_position = Vector3(0.0, 3.0, 0.0)
	fighter.velocity_self = Vector2.ZERO
	fighter.velocity_knockback = Vector2.ZERO
	var frames := 0
	for i in 120:
		await physics_frame
		frames += 1
		if fighter.grounded:
			break
	_check(absi(frames - land) <= 1, "predicted landing frame matches (%d vs %d)" % [land, frames])
	world.free()


## Predict follows launches through ground contact: the traction slide and its
## end, a non-tumble landing, a knockdown and a bounce.
func _test_predict_ground_contact() -> void:
	# Name, feet height (m), knockback, hitstun, tumble.
	var cases: Array[Array] = [
		["ground slide", 0.0, Vector2(1.5, 0.0), 30, false],
		["slide cut short by the end of hitstun", 0.0, Vector2(2.0, 0.0), 5, false],
		["landing in hitstun", 0.5, Vector2(1.5, -0.3), 40, false],
		["shallow tumble landing", 1.0, Vector2(2.6, -0.45), 60, true],
		["bounce", 1.0, Vector2(0.5, -3.0), 60, true],
	]
	for case in cases:
		var world := _world()
		var stage := world.ai_world.stage_model
		var fighter := _add_fighter(world, HORSE, Vector3(-4.0, case[1], 0.0), func(_f: int) -> InputFrame: return _input())
		await _frames(1)
		fighter.change_state(HitstunState.new(fighter, case[3], case[4]))
		fighter.velocity_self = Vector2.ZERO
		fighter.velocity_knockback = case[2]
		var snapshot := FighterSnapshot.new()
		snapshot.capture(fighter, 0, 0, world.fighters)
		var path := PackedVector2Array()
		Predict.trajectory(snapshot, 40, stage, path)
		var land := Predict.frames_to_land(Predict.body_from(snapshot), stage, 40, true)
		var land_fast := Predict.frames_to_land_fast(snapshot, stage, 40, PackedVector2Array())
		var worst := 0.0
		var contact := -1
		for i in range(1, 41):
			var falling := fighter.velocity_self.y
			await physics_frame
			worst = maxf(worst, path[i].distance_to(Units.point_to_units(fighter.global_position)))
			if contact < 0 and falling < 0.0 and fighter.velocity_self.y == 0.0:
				contact = i
		_check(worst <= 1.0, "predicted %s matches the game for 40 frames (off by %.2f)" % [case[0], worst])
		if case[1] > 0.0:
			_check(contact > 0 and absi(land - contact) <= 1 and absi(land_fast - contact) <= 1,
					"predicted first contact of the %s (%d and %d vs %d)" % [case[0], land, land_fast, contact])
		world.free()


## The hit query's "will hit" agrees with HitResolver in randomized
## close-range trials: grounded moves (and dash attacks) at standing targets.
func _test_hit_query_agreement() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var slots: Array[StringName] = [Moveset.JAB, Moveset.FORWARD_TILT, Moveset.UP_TILT, Moveset.DOWN_TILT,
			Moveset.FORWARD_SMASH, Moveset.UP_SMASH, Moveset.DOWN_SMASH, Moveset.DASH_ATTACK, Moveset.GRAB, Moveset.DASH_GRAB]
	var trials := 80
	var agree := 0
	var hits := 0
	for trial in trials:
		var attacker_data: FighterData = CAT if trial % 2 == 0 else BEAR
		var target_data: FighterData = BEAR if trial % 3 == 0 else CAT
		var slot := slots[trial % slots.size()]
		var gap := rng.randf_range(-2.6, 2.6)
		var world := _world()
		var cpu := _add_cpu(world, attacker_data, Vector3(0.0, 0.0, 0.0), 9, CpuController.Mode.STAND)
		var attacker := world.fighters[0]
		var target := _add_fighter(world, target_data, Vector3(gap, 0.0, 0.0), func(_f: int) -> InputFrame: return _input())
		attacker.facing = 1 if rng.randf() < 0.7 else -1
		await _frames(2)
		var me := FighterSnapshot.new()
		me.capture(attacker, 0, world.ai_world.frame, world.fighters)
		var them := FighterSnapshot.new()
		them.capture(target, 1, world.ai_world.frame, world.fighters)
		var path := PackedVector2Array()
		Predict.trajectory(them, CpuController.PATH_FRAMES, world.ai_world.stage_model, path)
		var dashing := slot == Moveset.DASH_ATTACK or slot == Moveset.DASH_GRAB
		var approach := 1 << MoveBook.Approach.DASH if dashing else 1 << MoveBook.Approach.STAND
		var only := func(p: MoveProfile) -> bool: return p.slot == slot
		var options := MoveBook.of(attacker_data.moveset).moves_hitting(me, them, path, 40,
				world.ai_world.stage_model, approach, only)
		var predicted := not options.is_empty()
		var option: MoveBook.Option = options[0] if predicted else MoveBook.Option.new(
				MoveBook.of(attacker_data.moveset).get_profile(slot),
				MoveBook.Approach.DASH if dashing else MoveBook.Approach.STAND,
				attacker.facing if not MoveBook.of(attacker_data.moveset).get_profile(slot).turns_to_stick else (1 if gap > 0 else -1), 0, 0)
		cpu.force_plan(func(p: InputPlan) -> void: cpu.build_attack(p, option))
		await _frames(45)
		var actual := target.last_hit != null or target.last_attacker != null
		if actual == predicted:
			agree += 1
		if actual:
			hits += 1
		world.free()
	_check(agree >= trials * 0.95, "hit query agrees with HitResolver in %d/%d trials (%d hits)" % [agree, trials, hits])

## Wraps a controller: records every InputFrame and checks the poll changed
## nothing about the fighter (AI acts only through inputs).
class RecordingController extends FighterController:
	var inner: FighterController
	var frames: Array[PackedFloat32Array] = []
	var too_long := 0
	var tampered := 0

	func _init(p_inner: FighterController) -> void:
		inner = p_inner

	func poll(fighter: Fighter) -> InputFrame:
		var before := _fingerprint(fighter)
		var state := fighter.state
		var input := inner.poll(fighter)
		if fighter.state != state or _fingerprint(fighter) != before:
			tampered += 1
		if input.stick.length() > 1.0001 or input.cstick.length() > 1.0001:
			too_long += 1
		frames.append(PackedFloat32Array([input.stick.x, input.stick.y, input.cstick.x, input.cstick.y,
				float(input.attack), float(input.special), float(input.jump), float(input.shield), float(input.smash), float(input.grab)]))
		return input

	static func _fingerprint(f: Fighter) -> PackedFloat32Array:
		return PackedFloat32Array([f.global_position.x, f.global_position.y, f.velocity_self.x, f.velocity_self.y,
				f.velocity_knockback.x, f.velocity_knockback.y, f.facing, f.percent, f.jumps_used, f.shield_hp,
				f.hitlag_frames, f.state.frame])


## Two CPU vs CPU runs with the same seeds produce the same inputs; sticks
## stay in range and the AI never touches fighter state.
func _test_cpu_determinism_and_inputs() -> void:
	var runs: Array[Array] = []
	for run in 2:
		var world := _world()
		var recorders: Array[RecordingController] = []
		for i in 2:
			var cpu := _add_cpu(world, CAT if i == 0 else BEAR, Vector3(-4.5 if i == 0 else 4.5, 0.0, 0.0), 9, CpuController.Mode.FIGHT, 1000 + i)
			var recorder := RecordingController.new(cpu)
			world.fighters[i].controller = recorder
			recorders.append(recorder)
		await _frames(1200)
		runs.append([recorders[0].frames, recorders[1].frames])
		if run == 0:
			_check(recorders[0].too_long + recorders[1].too_long == 0, "CPU sticks never exceed length 1")
			_check(recorders[0].tampered + recorders[1].tampered == 0, "CPUs change fighters only through inputs (%d)" % (recorders[0].tampered + recorders[1].tampered))
			var acted := false
			for frame: PackedFloat32Array in recorders[0].frames:
				acted = acted or frame[4] > 0.0 or frame[8] > 0.0
			_check(acted, "a level 9 CPU attacks within 20 seconds")
		world.free()
	var same: bool = runs[0][0] == runs[1][0] and runs[0][1] == runs[1][1]
	_check(same, "same seed, same CPU inputs for 1200 frames")


## Frames from the start of a scripted forward smash to the CPU's first
## defensive input, per trial (-1: never defended).
func _reaction_trials(level: int, trials: int) -> Array[int]:
	var results: Array[int] = []
	for trial in trials:
		var world := _world()
		var smash_at := 4
		var attacker := _add_fighter(world, BEAR, Vector3(-1.0, 0.0, 0.0), func(f: int) -> InputFrame:
			var input := _input()
			input.smash = f == smash_at
			return input)
		attacker.facing = 1
		var cpu := _add_cpu(world, CAT, Vector3(1.0, 0.0, 0.0), level, CpuController.Mode.FIGHT, 50 + trial)
		# Only defence is under test: no attacks of its own.
		cpu.params.follow_through = 0.0
		var reaction := -1
		for i in 45:
			await physics_frame
			if reaction < 0 and cpu.telemetry.defends > 0:
				reaction = i + 1 - smash_at
		results.append(reaction)
		world.free()
	return results


## The same scripted forward smash is defended later by level 3 than by level 9,
## and never sooner than the reaction time after it starts.
func _test_cpu_reaction() -> void:
	var low := await _reaction_trials(3, 12)
	var high := await _reaction_trials(9, 12)
	var difficulty := CpuDifficulty.load_default()
	var too_soon := 0
	for pair: Array in [[low, difficulty.sample(CpuDifficulty.skill_for_level(3)).reaction_frames],
			[high, difficulty.sample(CpuDifficulty.skill_for_level(9)).reaction_frames]]:
		for reaction: int in pair[0]:
			if reaction >= 0 and reaction < pair[1]:
				too_soon += 1
	var mean := func(values: Array[int]) -> float:
		var total := 0.0
		for value in values:
			total += value if value >= 0 else 60
		return total / values.size()
	_check(too_soon == 0, "no CPU defends sooner than its reaction time (%d early)" % too_soon)
	_check(mean.call(low) > mean.call(high), "level 3 defends later than level 9 (%.1f vs %.1f frames)" % [mean.call(low), mean.call(high)])
	var defended := 0
	for reaction in high:
		defended += 1 if reaction >= 0 else 0
	_check(defended >= high.size() * 0.6, "level 9 defends a slow forward smash most of the time (%d/%d)" % [defended, high.size()])


## Share of trials where a CPU at [param level] hits a Bear during the endlag
## of a forward smash it whiffed.
func _punish_rate(level: int, trials: int) -> float:
	var punished := 0
	var move := BEAR.moveset.forward_smash
	var endlag_start := MoveBook.of(BEAR.moveset).get_profile(Moveset.FORWARD_SMASH).active_end
	for trial in trials:
		var world := _world()
		var smash_at := 3
		# Far enough behind the Bear that the CPU can't reach it before the endlag.
		var bear := _add_fighter(world, BEAR, Vector3(-2.5, 0.0, 0.0), func(f: int) -> InputFrame:
			var input := _input()
			input.smash = f == smash_at
			return input)
		bear.facing = -1
		_add_cpu(world, CAT, Vector3(2.5, 0.0, 0.0), level, CpuController.Mode.FIGHT, 300 + trial)
		var hit_at := [-1]
		bear.hit_taken.connect(func(info: HitInfo) -> void:
			if not info.shielded and hit_at[0] < 0:
				hit_at[0] = (bear.controller as ScriptedController).frame)
		await _frames(move.total_frames + 8)
		var frame: int = hit_at[0] - smash_at + 1
		if hit_at[0] >= 0 and frame > endlag_start and frame <= move.total_frames + 2:
			punished += 1
		world.free()
	return float(punished) / trials


func _test_cpu_punish() -> void:
	var high := await _punish_rate(9, 12)
	var low := await _punish_rate(1, 12)
	_check(high >= 0.9, "level 9 punishes a whiffed forward smash (%.0f%%)" % (high * 100.0))
	_check(low <= 0.2, "level 1 rarely punishes it (%.0f%%)" % (low * 100.0))


## Each level plays 60 s against a stand dummy without self-destructing.
func _test_cpu_no_self_destructs() -> void:
	var total := 0
	var details: PackedStringArray = []
	var arenas: Array[PackedScene] = []
	for data in _load_stages():
		arenas.append(data.load_scene())
	for level in range(1, 10):
		var world := _world(arenas[level % arenas.size()])
		var dummy := _add_cpu(world, BEAR, Vector3(3.0, 0.0, 0.0), 3, CpuController.Mode.STAND, level)
		var cpu := _add_cpu(world, CAT, Vector3(-3.0, 0.0, 0.0), level, CpuController.Mode.FIGHT, 700 + level)
		var fighter := world.fighters[1]
		# A self-destruct: a KO after standing on the stage (or a ledge) since the last hit.
		var safe := [true]
		fighter.hit_taken.connect(func(info: HitInfo) -> void:
			if not info.shielded:
				safe[0] = false)
		var sds := [0]
		fighter.knocked_out.connect(func(_f: Fighter) -> void:
			if safe[0]:
				sds[0] += 1)
		for i in 3600:
			await physics_frame
			if fighter.hitlag_frames == 0 and (fighter.grounded and not (fighter.state is HitstunState \
					or fighter.state is KnockdownState) or fighter.state is LedgeHangState or fighter.state is RespawnState):
				safe[0] = true
		total += sds[0]
		details.append("lv%d %d SD, dealt %.0f%%/%d KO" % [level, sds[0], world.fighters[0].percent, fighter.kos])
		world.free()
	_check(total == 0, "no self-destructs in 60 s per level (%s)" % ", ".join(details))
	print("vs stand dummy: ", ", ".join(details))


## From a grid of offstage starts the planner says are recoverable, level 9
## gets back at least 98% of the time and level 1 at least 80%.
func _test_cpu_recovery_grid() -> void:
	var starts: Array[Array] = []
	for data: FighterData in [CAT, BEAR]:
		for dx: float in [12.0, 30.0, 50.0]:
			for dy: float in [15.0, -10.0, -35.0]:
				for velocity: Vector2 in [Vector2(0.8, 0.5), Vector2(0.0, -0.5)]:
					starts.append([data, dx, dy, velocity])
	var probe := _world()
	var stage := probe.ai_world.stage_model
	var recoverable: Array[Array] = []
	for start in starts:
		var data: FighterData = start[0]
		var body := Predict.Body.new(data.stats, Vector2(stage.main_right + start[1], stage.main_top + start[2]), start[3])
		var plan_start := RecoveryPlanner.Start.new()
		plan_start.body = body
		plan_start.jumps_left = data.stats.jump_count - 1
		plan_start.special = data.moveset.up_special
		plan_start.special_rise = RecoveryPlanner.special_reach(plan_start.special, data.stats).y
		if not RecoveryPlanner.successful(plan_start, 8, stage).is_empty():
			recoverable.append(start)
	probe.free()
	_check(recoverable.size() >= starts.size() / 2, "most grid starts are recoverable (%d/%d)" % [recoverable.size(), starts.size()])
	for level: int in [9, 1]:
		var made := 0
		var failed: PackedStringArray = []
		for start in recoverable:
			var world := _world()
			var data: FighterData = start[0]
			var cpu := _add_cpu(world, data, Vector3.ZERO, level, CpuController.Mode.FIGHT, 900)
			var fighter := world.fighters[0]
			var origin := world.ai_world.stage_model
			fighter.global_position = Vector3(Units.to_meters(origin.main_right + start[1]), Units.to_meters(origin.main_top + start[2]), 0.0)
			fighter.velocity_self = start[3]
			fighter.grounded = false
			fighter.jumps_used = 1
			fighter.change_state(AirState.new(fighter))
			var back := false
			for i in 360:
				await physics_frame
				if fighter.state is LedgeHangState or fighter.grounded and not origin.is_offstage(Units.point_to_units(fighter.global_position)):
					back = true
					break
				if fighter.falls > 0:
					break
			if back:
				made += 1
			else:
				failed.append("%s %+.0f,%+.0f" % [data.display_name, start[1], start[2]])
			cpu.plan.clear()
			world.free()
		var rate := float(made) / maxi(recoverable.size(), 1)
		var needed := 0.98 if level == 9 else 0.8
		_check(rate >= needed, "level %d recovers from %.0f%% of recoverable starts (failed: %s)" % [level, rate * 100.0, ", ".join(failed)])


## Recovery plans play out in the game as the planner simulated them:
## fast-falling starts, double jump into up special, Bear's steered up special.
func _test_recovery_fidelity() -> void:
	# Character, feet, velocity, fast falling, jumps left, jump frame, special frame.
	var cases: Array[Array] = [
		[CAT, Vector2(86, -60), Vector2(0, -2.4), true, 1, 1, 2],
		[CAT, Vector2(86, -60), Vector2(0, -2.4), true, 1, 1, 9],
		[CAT, Vector2(86, -60), Vector2(0, -2.4), true, 0, -1, 1],
		[CAT, Vector2(95, -40), Vector2(0.5, -1.0), false, 1, 3, 15],
		[BEAR, Vector2(-100, -50), Vector2(0, -1.0), false, 1, 1, 12],
		[BEAR, Vector2(100, -40), Vector2(0, -2.8), true, 0, -1, 1],
		[_gadget(), Vector2(110, -45), Vector2(0, -1.0), false, 1, 1, 12],
		[_gadget(), Vector2(-118, 4), Vector2(0, -2.0), false, 0, -1, 3],
		# Beside and above the ledge: a stick that points down too early would fast-fall.
		[_gadget(), Vector2(91, -3), Vector2(0, 0), false, 1, -1, 1],
		[_gadget(), Vector2(100, 40), Vector2(-0.5, 0.5), false, 1, -1, 1],
	]
	for c in cases:
		var data: FighterData = c[0]
		var world := _world()
		var cpu := _add_cpu(world, data, Vector3.ZERO, 9, CpuController.Mode.STAND)
		var f := world.fighters[0]
		await _frames(1)
		f.change_state(AirState.new(f))
		f.global_position = Vector3(c[1].x, c[1].y, 0.0) / Units.PER_METER
		f.velocity_self = c[2]
		f.fast_falling = c[3]
		f.jumps_used = data.stats.jump_count - c[4]
		f.grounded = false
		var plan := RecoveryPlanner.Plan.new()
		plan.jump_at = c[5]
		plan.special_at = c[6]
		RecoveryPlanner.simulate(RecoveryPlanner.Start.of(f), plan, world.ai_world.stage_model, true)
		cpu.poll(f)
		cpu.force_plan(func(_p: InputPlan) -> void: pass)
		RecoverSituation.new()._follow(cpu, plan)
		cpu.plan.committed = true
		var worst := 0.0
		var ended := false
		for i in plan.path.size():
			await physics_frame
			if f.state is LedgeHangState or f.grounded:
				ended = true
				break
			worst = maxf(worst, Units.point_to_units(f.global_position).distance_to(plan.path[i]))
		var name := "%s from %s (jump %d, special %d)" % [data.display_name, c[1], c[5], c[6]]
		_check(plan.success and ended, "%s: the planned recovery works in the game" % name)
		_check(worst < 0.5, "%s: the game follows the planned path (off by %.2f)" % [name, worst])
		world.free()


## The same kill-percent hit: a level 9 CPU's DI survives it where a no-DI dummy dies.
func _di_survives(percent: float, level: int) -> bool:
	var world := _world()
	var attacker := _add_fighter(world, BEAR, Vector3(3.6, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := _input()
		input.smash = f == 3
		return input)
	attacker.facing = 1
	var mode := CpuController.Mode.FIGHT if level > 0 else CpuController.Mode.STAND
	var cpu := _add_cpu(world, CAT, Vector3(5.0, 0.0, 0.0), maxi(level, 1), mode, 11)
	# Stand still until hit (the hit clears forced plans).
	cpu.force_plan(func(p: InputPlan) -> void: p.wait(200))
	var victim := world.fighters[1]
	victim.facing = -1
	await _frames(2)
	victim.percent = percent
	await _frames(240)
	var alive := victim.falls == 0
	var hit := victim.last_hit != null and not victim.last_hit.shielded
	world.free()
	return alive or not hit


func _test_cpu_di() -> void:
	var kill_percent := -1.0
	for percent in range(60, 200, 4):
		if not await _di_survives(percent, 0):
			kill_percent = percent
			break
	_check(kill_percent > 0.0, "a no-DI dummy dies to Bear's forward smash at %.0f%%" % kill_percent)
	if kill_percent > 0.0:
		_check(await _di_survives(kill_percent, 9), "a level 9 CPU's DI survives it at %.0f%%" % kill_percent)


## Share of trials in which a CPU at [param level] grabs a dummy that never
## stops shielding within [param frames] frames, and the grabs' slots.
func _grab_rate(level: int, trials: int, frames: int) -> float:
	var grabbed := 0
	for trial in trials:
		var world := _world()
		_add_cpu(world, BEAR, Vector3(1.5, 0.0, 0.0), 3, CpuController.Mode.SHIELD, trial)
		_add_cpu(world, CAT, Vector3(-1.5, 0.0, 0.0), level, CpuController.Mode.FIGHT, 400 + trial)
		if await _frames_until(world.fighters[0], &"Grabbed", frames) > 0:
			grabbed += 1
		world.free()
	return float(grabbed) / trials


## CPUs learn to grab shields at level 3 and get better at it; levels 1-2 never do.
func _test_cpu_grabs_shields() -> void:
	var rates: Dictionary[int, float] = {}
	for level: int in [1, 2, 3, 9]:
		rates[level] = await _grab_rate(level, 10, 300)
	print("grabs a shield dummy within 5 s: lv1 %.0f%%, lv2 %.0f%%, lv3 %.0f%%, lv9 %.0f%%" % [
			rates[1] * 100.0, rates[2] * 100.0, rates[3] * 100.0, rates[9] * 100.0])
	_check(rates[1] == 0.0 and rates[2] == 0.0, "levels 1-2 don't grab")
	_check(rates[3] > 0.0, "level 3 grabs shields sometimes (%.0f%%)" % (rates[3] * 100.0))
	_check(rates[9] >= 0.9, "level 9 grabs shields reliably (%.0f%%)" % (rates[9] * 100.0))

	# Having grabbed, a level 9 throws rather than letting go.
	var thrown := 0
	for trial in 8:
		var world := _world()
		var dummy := _add_cpu(world, BEAR, Vector3(1.0, 0.0, 0.0), 3, CpuController.Mode.SHIELD, trial)
		_add_cpu(world, CAT, Vector3(-1.0, 0.0, 0.0), 9, CpuController.Mode.FIGHT, 500 + trial)
		assert(dummy)
		if await _frames_until(world.fighters[0], &"Grabbed", 300) > 0 and await _frames_until(world.fighters[0], &"Hitstun", 120) > 0:
			thrown += 1
		world.free()
	_check(thrown >= 7, "level 9 throws what it grabs (%d/8)" % thrown)


## Average frames a CPU at [param level] stays grabbed at 60%.
func _cpu_hold_time(level: int, trials: int) -> float:
	var total := 0
	for trial in trials:
		var world := _world()
		var grabber := _add_fighter(world, CAT, Vector3(-0.5, 0.0, 0.0), _grab_script(3))
		grabber.facing = 1
		var cpu := _add_cpu(world, CAT, Vector3(0.5, 0.0, 0.0), level, CpuController.Mode.FIGHT, 600 + trial)
		cpu.force_plan(func(p: InputPlan) -> void: p.wait(9))
		var victim := world.fighters[1]
		victim.percent = 60.0
		if await _frames_until(victim, &"Grabbed", 9) < 0:
			_check(false, "the grab for the CPU mash test connects")
		while victim.state is GrabbedState:
			await physics_frame
			total += 1
		world.free()
	return float(total) / trials


## Higher levels mash out faster, never starting before their reaction time;
## levels 1-2 wait out the whole hold, as in Smash.
func _test_cpu_mash_out() -> void:
	var full := SmashFormulas.grab_frames(60.0)
	var times: Dictionary[int, float] = {}
	for level: int in [1, 3, 6, 9]:
		times[level] = await _cpu_hold_time(level, 4)
	print("CPU hold time at 60%% (%.0f unmashed): lv1 %.0f, lv3 %.0f, lv6 %.0f, lv9 %.0f" % [full, times[1], times[3], times[6], times[9]])
	_near(times[1], full, 1.0, "level 1 doesn't mash")
	_check(times[3] < full * 0.75 and times[6] < times[3] and times[9] < times[6], "higher levels mash out faster")
	var params := CpuDifficulty.load_default().sample(1.0)
	var fastest := (full - params.reaction_frames) / (1.0 + SmashFormulas.MASH_BUTTON_FRAMES / 2.0) + params.reaction_frames
	_check(times[9] >= fastest, "level 9 doesn't mash before it could react (%.0f, at least %.0f)" % [times[9], fastest])


## A CPU that sees a grab coming doesn't answer with its shield.
func _test_cpu_answers_grabs() -> void:
	var shielded := 0
	var defended := 0
	for trial in 12:
		var world := _world()
		# A slowed-down grab, so there is time to see it.
		var data := BEAR.duplicate() as FighterData
		data.moveset = BEAR.moveset.duplicate() as Moveset
		data.moveset.grab = BEAR.moveset.grab.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as MoveData
		data.moveset.grab.total_frames = 70
		for box in data.moveset.grab.hitboxes:
			box.start_frame = 30
			box.end_frame = 33
		var grabber := _add_fighter(world, data, Vector3(-0.8, 0.0, 0.0), _grab_script(4))
		grabber.facing = 1
		var cpu := _add_cpu(world, CAT, Vector3(0.8, 0.0, 0.0), 9, CpuController.Mode.FIGHT, 800 + trial)
		# Only defence is under test, against this grab only.
		cpu.params.follow_through = 0.0
		cpu.params.anticipation = 0.0
		for i in 34:
			await physics_frame
			if cpu.telemetry.defends > 0 and cpu.tactic == &"shield":
				shielded += 1
				break
		defended += 1 if cpu.telemetry.defends > 0 else 0
		world.free()
	_check(defended >= 7, "level 9 reacts to a slow grab most of the time (%d/12)" % defended)
	_check(shielded == 0, "a CPU doesn't shield a grab it sees (%d/12)" % shielded)

#endregion


## High-level CPUs get out of a hazard's way once they've had time to see its
## warning; low levels often don't notice.
func _test_cpu_leaves_hazard() -> void:
	# Stage, which visit, where the CPU stands and where its opponent, seen from 1 second before the strike.
	var cases: Array[Array] = [
		["amazon", 0, Vector2(7.0, 0.0), Vector2(-6.5, 0.0)],
		["serengeti", 0, Vector2(3.0, 0.0), Vector2(-7.5, 0.0)],
		["arctic", 0, Vector2(0.4, 0.0), Vector2(-6.5, 0.0)],
		["yellowstone", 0, Vector2(0.3, -0.56), Vector2(-6.5, 0.0)],
		["tokyo", 0, Vector2(3.4, 2.8), Vector2(-4.5, 0.0)],
		["fenway", 0, Vector2(-6.0, 0.0), Vector2(6.5, 0.0)],
	]
	for case in cases:
		var hit: Dictionary[int, int] = {}
		for level: int in [1, 9]:
			hit[level] = 0
			for i in 16:
				var world := _world(_stage_scene(case[0]))
				_add_cpu(world, BEAR, Vector3(case[3].x, case[3].y, 0.0), 3, CpuController.Mode.STAND, i)
				_add_cpu(world, CAT, Vector3(case[2].x, case[2].y, 0.0), level, CpuController.Mode.FIGHT, 40 + i)
				var hazard := world.stage.hazard as TimedHazard
				hazard.visit = case[1]
				hazard.frame = TimedHazard.wait_before(case[1]) + TimedHazard.WARNING - 60
				var was_hit := [false]
				world.fighters[1].hit_taken.connect(func(info: HitInfo) -> void:
					if info.attacker_name != BEAR.display_name and not info.shielded:
						was_hit[0] = true)
				await _frames(150)
				hit[level] += int(was_hit[0])
				world.free()
		_check(hit[9] <= 2, "level 9 gets out of the hazard's way on %s (hit %d of 16 times)" % [case[0], hit[9]])
		print("hit by the hazard on %s: level 1 %d/16, level 9 %d/16" % [case[0], hit[1], hit[9]])


## CPUs who are knocked into a gap, off a side roof or far out get back, on every
## stage: if the planner finds a way from there, a level 9 makes it.
func _test_cpu_recovers_everywhere() -> void:
	for data in _load_stages():
		var probe := _world(data.load_scene())
		var model := probe.ai_world.stage_model
		var starts: Array[Vector2] = []
		for point in model.ledge_points:
			for out: float in [14.0, 34.0]:
				var side := 1.0 if model.edge_distance(point.x + 3.0) < 0.0 else -1.0
				var start := Vector2(point.x + side * out, point.y - 22.0)
				# A gap can be narrower than that.
				if model.edge_distance(start.x) < 0.0:
					starts.append(start)
		probe.free()
		var tried := 0
		var failed: PackedStringArray = []
		for start in starts:
			var world := _world(data.load_scene())
			if world.stage.hazard:
				world.stage.hazard.enabled = false
			_add_cpu(world, CAT, Vector3.ZERO, 9, CpuController.Mode.FIGHT, 77)
			var fighter := world.fighters[0]
			fighter.global_position = Vector3(start.x, start.y, 0.0) / Units.PER_METER
			fighter.velocity_self = Vector2(0.0, -0.5)
			fighter.grounded = false
			fighter.jumps_used = 1
			fighter.change_state(AirState.new(fighter))
			await _frames(1)
			var back := false
			tried += 1
			for i in 300:
				await physics_frame
				if fighter.state is LedgeHangState or fighter.grounded:
					back = true
				if back or fighter.falls > 0:
					break
			if not back:
				failed.append(str(start))
			world.free()
		_check(tried >= 4 and failed.is_empty(), "%s: a level 9 gets back from all around it (%d of %d, not from %s)" % [
				data.display_name, tried - failed.size(), tried, ", ".join(failed)])


## CPUs notice projectiles after their reaction time, shoot from a distance and
## leave moves alone that can't work.
func _test_cpu_shots() -> void:
	var gadget := _gadget()
	var profile := MoveBook.of(gadget.moveset).get_profile(Moveset.JAB)
	_check(profile.shoots and profile.has_hitboxes() and profile.startup == 8, "the move book knows a projectile move")
	var path := PackedVector2Array()
	path.resize(46)
	path.fill(Vector2(60.0, 0.0))
	var arrives := profile.first_contact(Vector2.ZERO, PackedVector2Array(), 1, 0, path, CAT.stats.hurt_pill())
	_check(arrives > 18 and arrives < 26, "and when it arrives (frame %d)" % arrives)

	# A level 9 CPU deals with most shots from across the stage; level 1 hardly any.
	var hurt: Dictionary[int, int] = {9: 0, 1: 0}
	for level: int in hurt:
		for trial in 6:
			var world := _world()
			var presses := {}
			for f in range(10, 400, 60):
				presses[f] = "attack"
			var shooter := _add_fighter(world, gadget, Vector3(-5.0, 0.0, 0.0), _press(presses))
			shooter.facing = 1
			var cpu := _add_cpu(world, CAT, Vector3(4.5, 0.0, 0.0), level, CpuController.Mode.FIGHT, 40 + trial)
			# Nothing but defending: it stays where the shots go.
			cpu._situations = [HitReactionSituation.new(), DefendSituation.new()] as Array[CpuSituation]
			world.fighters[1].hit_taken.connect(func(info: HitInfo) -> void:
				if not info.shielded:
					hurt[level] += 1)
			await _frames(400)
			world.free()
	_check(hurt[9] * 2 < hurt[1], "level 9 answers projectiles better than level 1 (hit %d and %d times)" % [hurt[9], hurt[1]])

	var world := _world()
	var cpu := _add_cpu(world, gadget, Vector3(-6.0, 0.0, 0.0), 9)
	cpu.personality.zoning = 1.0
	cpu.personality.aggression = -0.5
	_add_fighter(world, CAT, Vector3(6.0, 0.0, 0.0), _press({}))
	await _frames(600)
	_check(cpu.telemetry.moves.get(Moveset.JAB, 0) >= 3, "a character that likes its distance shoots (%s)" % cpu.telemetry.moves)
	world.free()

	world = _world()
	cpu = _add_cpu(world, gadget, Vector3(0.0, 0.0, 0.0), 9)
	var target := _add_fighter(world, CAT, Vector3(1.5, 0.0, 0.0), _press({}))
	target.facing = 1
	await _frames(30)
	var show_off := MoveBook.of(gadget.moveset).get_profile(Moveset.SIDE_SPECIAL)
	_check(target.facing == -1 or not cpu.allowed_move(show_off), "it doesn't show off to someone's back")
	world.free()


## The center-facing bough is a first jump, and a fighter can drop from the perch onto it.
func _test_serengeti_fork() -> void:
	var world := _world(_stage_scene("serengeti"))
	world.stage.hazard.enabled = false
	var model := world.ai_world.stage_model
	_near(model.ground_below(Vector2(32.5, 60.0)), 28.5, 0.01, "the broad crown is gone over the center-facing bough")
	_near(model.ground_below(Vector2(62.5, 60.0)), 51.5, 0.01, "the high perch is outboard")
	_near(model.ground_below(Vector2(76.0, 60.0)), 0.0, 0.01, "the high perch leaves open deck on the outside")
	var challenger := _add_fighter(world, CAT, Vector3(3.25, 0.0, 0.0), func(f: int) -> InputFrame:
		var input := InputFrame.new()
		input.jump = f >= 6 and f <= 15
		return input)
	var dropper := _add_fighter(world, CAT, Vector3(5.4, 5.15, 0.0), func(f: int) -> InputFrame:
		var input := InputFrame.new()
		input.stick.y = -1.0 if f == 10 else 0.0
		return input)
	await _frames(8)
	_check(dropper.grounded, "the outside perch is landable")
	await _frames(52)
	_near(challenger.global_position.y, 2.85, 0.02, "one full hop gets from the deck to the lower bough")
	_near(dropper.global_position.y, 2.85, 0.02, "dropping from the perch's inner edge lands on the bough")
	world.free()


## The gap gives time for a dash on the deck, then a jump through the next pack.
func _test_serengeti_herd_pocket() -> void:
	for visit in [0, 1]:
		var world := _world(_stage_scene("serengeti"))
		var hazard := world.stage.hazard as StampedeHazard
		var way := 1 if visit == 0 else -1
		var runner := _add_fighter(world, CAT, Vector3.ZERO, func(f: int) -> InputFrame:
			var input := InputFrame.new()
			if f > 5 and f < 38:
				input.stick.x = -way
				input.jump = f >= 11
			return input)
		await _frames(5)
		hazard.load_state([0, visit, TimedHazard.wait_before(visit) + TimedHazard.WARNING + 82, 0])
		var contacts: Array[String] = []
		runner.hit_taken.connect(func(_info: HitInfo) -> void:
			contacts.append("frame %d at %s" % [hazard.strike_frame(), runner.global_position]))
		await _frames(5)
		_check(runner.grounded and runner.percent == 0.0 and runner.global_position.x * way < -0.5,
				"visit %d: fighter can dash on the deck after the first pack" % visit)
		await _frames(45)
		_check(runner.percent == 0.0 and runner.falls == 0, "visit %d: fighter can jump over the second pack (%s)" % [visit, contacts])
		world.free()
		var lingered := await _meet_hazard("serengeti", visit, -85, Vector2.ZERO, 45)
		_check(lingered.hits == 1, "visit %d: staying in the pocket lets the second pack hit" % visit)


## The packs, their dust and what the CPU sees agree in both directions and after a rewind.
func _test_serengeti_herd_replay() -> void:
	for visit in [0, 1]:
		var world := _world(_stage_scene("serengeti"))
		var cpu := _add_cpu(world, CAT, Vector3.ZERO, CpuController.DEBUG_LEVEL, CpuController.Mode.STAND)
		await _frames(4)
		world.set_physics_process(false)
		var hazard := world.stage.hazard as StampedeHazard
		var way := 1 if visit == 0 else -1
		var strike_start := TimedHazard.wait_before(visit) + TimedHazard.WARNING
		hazard.load_state([0, visit, strike_start - 60, 0])
		hazard.sync_visuals()
		_check(hazard.dust_left.visible == (way > 0) and hazard.dust_right.visible == (way < 0), "dust warns at the entry edge")
		hazard.load_state([0, visit, strike_start + 87, 0])
		hazard.sync_visuals()
		var saved := hazard.save_state()
		var zones := hazard.danger_zones()
		var lead_dust := hazard.dust_packs[0].position.x
		var trail_dust := hazard.dust_packs[1].position.x
		_check(zones.size() == 2 and lead_dust * way > 0 and trail_dust * way < 0, "each pack has its own zone and dust plume")
		_check(hazard.dust_packs[0].visible and hazard.dust_packs[1].visible, "both plumes mark the gap in the center")
		var ai := HazardSituation.new()
		cpu.fighter = world.fighters[0]
		cpu.me = world.ai_world.view(0, 0)
		cpu.hazard_in = 0
		_check(not ai.applies(cpu) and cpu.hazard_noticed, "the CPU can stand in the gap without shielding")
		var ahead := HazardSituation.room_before(cpu, way)
		var behind := HazardSituation.room_before(cpu, -way)
		_check(ahead > 0.0 and ahead < 30.0 and behind > 0.0 and behind < 30.0,
				"the CPU has some room to move at either end of the gap")
		if zones.size() == 2:
			_check(HazardSituation.zone_ahead(cpu, way) == zones[0] and HazardSituation.zone_ahead(cpu, -way) == zones[1],
					"the CPU sees the correct pack ahead in each direction")
			cpu.me.position.x = zones[1].get_center().x
			_check(ai.applies(cpu), "the CPU avoids the second pack as well as the first")
		var animal := hazard.animals[0]
		var animal_pose := animal.transform
		var material := animal.material_override as ShaderMaterial
		var stride: float = material.get_shader_parameter(&"stride")
		for i in 18:
			hazard.step([], 1.0)
		hazard.sync_visuals()
		hazard.load_state(saved)
		hazard.sync_visuals()
		_check(hazard.danger_zones() == zones and animal.transform == animal_pose and material.get_shader_parameter(&"stride") == stride,
				"rewinding restores the pack zones and the animals' stride")
		_check(hazard.dust_packs[0].position.x == lead_dust and hazard.dust_packs[1].position.x == trail_dust,
				"rewinding restores both dust plumes")
		hazard.enabled = false
		hazard.sync_visuals()
		_check(hazard.danger_zones().is_empty() and not animal.visible and not hazard.dust_left.visible and not hazard.dust_right.visible
				and not hazard.dust_packs[0].visible and not hazard.dust_packs[1].visible, "hazards off hides the stampede and its warning")
		world.free()


func _test_journey() -> void:
	var progress := JourneyProgress.new()
	var route := JourneyProgress.DATA
	var roster := _load_roster()
	var remaining := roster.duplicate()
	var places := _load_stages()
	_check(route.starters.size() == 7 and route.fights.size() == 9, "seven starters and nine stops")
	for animal in route.starters:
		_check(progress.is_unlocked(animal) and animal in remaining, "unique starter")
		remaining.erase(animal)
	for stop in route.fights:
		_check(stop.stage in places and stop.rival in remaining, "unique place and rival")
		places.erase(stop.stage)
		remaining.erase(stop.rival)
		_check(not progress.is_unlocked(stop.rival) and progress.recruit(stop), "first win")
		_check(progress.is_unlocked(stop.rival) and not progress.recruit(stop), "replay")
	_check(places.is_empty() and remaining.is_empty(), "whole roster and every stage")
	progress.last = route.fights.back().rival
	var config := ConfigFile.new()
	progress.save(config)
	progress.load_from(config, roster)
	_check(progress.wins.size() == 9 and progress.last == route.fights.back().rival, "progress round trip")
	config.set_value("journey", "wins", ["unknown", "rhino", "rhino", "huss"])
	progress.load_from(config, roster)
	_check(progress.wins.size() == 1 and progress.last in route.starters, "no skipped stops or locked picks")
	config.set_value("journey", "wins", 42)
	progress.load_from(config, roster)
	_check(progress.wins.is_empty(), "malformed wins")
