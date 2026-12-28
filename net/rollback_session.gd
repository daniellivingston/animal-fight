class_name RollbackSession
extends RefCounted
## Keeps two copies of a fight in step over a slow, lossy connection.
##
## Only inputs travel. Each device plays its own fighter's input a few frames
## late ([member input_delay]) and doesn't wait for the other player's: it
## predicts them (they keep holding what they held), and when the real inputs
## differ, goes back to the last correct frame and plays the frames since then
## again. So the fight never waits, unless the other player is more than
## [member max_prediction] frames behind.
##
## Every packet repeats all inputs the other side hasn't confirmed, so a lost
## packet costs nothing once the next one arrives. The two clocks are kept
## together by skipping a frame now and then on the device that is ahead.
##
## The host's copy is the reference: devices compare checksums, and if they
## differ (float math isn't identical on every platform), the host sends its
## state. docs/netcode.md explains the choices. Knows nothing about WebRTC: it
## hands packets to [member send] and gets them through [method receive].

enum Packet { INPUT = 1, STATE = 2 }

## Frames kept, a power of two. Has to cover the prediction and input delay of
## both sides.
const HISTORY := 128
const _MASK := HISTORY - 1

## Most frames to predict ahead of the other player's inputs. Beyond that, the
## fight pauses until they arrive: replaying more costs too much and looks wrong.
const MAX_PREDICTION := 12
const _MIN_PREDICTION := 7
## Time a rollback may take, in microseconds. Slow devices predict fewer frames.
const _ROLLBACK_BUDGET := 9000.0

## Input delay in frames. It hides latency that rollback would show, but feels
## sluggish, so it grows only once more than [constant _COMFORTABLE_ROLLBACK]
## frames would have to be corrected.
const MIN_DELAY := 2
const MAX_DELAY := 6
const _COMFORTABLE_ROLLBACK := 5
const _DELAY_REVIEW_TICKS := 30

## Frames between checksums.
const CHECK_INTERVAL := 16
const FRAME_MS := 1000.0 / Units.FRAMES_PER_SECOND

const _HEADER_SIZE := 30
const _NEVER := 1 << 40

var simulation: FightSimulation
## Index of the fighter played on this device.
var local_index := 0
var is_host := false
## Which round of the online match this is. Packets of other rounds are ignored.
var round_id := 0
## Called with each outgoing packet.
var send: Callable

## The next frame to simulate.
var frame := 0
var input_delay := MIN_DELAY
var max_prediction := MAX_PREDICTION
## The fight is paused because the other player's inputs haven't arrived.
var stalled := false

## Round trip time in milliseconds, smoothed. 0 until measured.
var rtt := 0.0
var jitter := 0.0
## Frames replayed by the latest rollback, and the number of rollbacks so far.
var last_rollback := 0
var rollbacks := 0
## Times the two copies differed (counted on the host, which then repairs them).
var desyncs := 0
## How far (meters) corrections moved each fighter since [method take_corrections].
var _corrections: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

var _snapshots: Array[Array] = []
var _local := PackedInt32Array()
var _remote := PackedInt32Array()
## The other player's input each frame was simulated with.
var _used := PackedInt32Array()
var _local_last := -1
var _remote_last := -1
## Earliest simulated frame whose prediction turned out wrong.
var _first_wrong := _NEVER
## Buttons pressed on ticks whose input wasn't used, so no tap gets lost.
var _missed_buttons := 0
## First input frame the other side is missing.
var _remote_ack := 0

var _ticks := 0
var _last_sent_tick := -100
var _last_change_tick := -100
var _next_wait_tick := 0
var _calm_reviews := 0
var _step_cost := 0.0

# Clock comparison: how far this device is ahead of the newest frame heard of,
# as seen from both sides. Half the difference is the real distance, however
# long packets take.
var _advantage := 0.0
var _remote_advantage := 0.0
var _remote_frame := 0
var _remote_frame_at := -1
var _echo_stamp := 0

var _checksums: Dictionary[int, int] = {}
var _last_check := 0
var _remote_check := Vector2i(-1, 0)
var _state_frame := -1


func _init(p_simulation: FightSimulation, p_local_index: int, p_round_id: int, p_send: Callable) -> void:
	simulation = p_simulation
	local_index = p_local_index
	is_host = local_index == 0
	round_id = p_round_id
	send = p_send
	_snapshots.resize(HISTORY)
	for inputs: PackedInt32Array in [_local, _remote, _used]:
		inputs.resize(HISTORY)
		inputs.fill(InputCodec.NEUTRAL)


## One physics tick: corrects the past if new inputs disagree with it, then
## simulates the next frame unless this device has to wait. [param packed] is the
## local player's input ([InputCodec]), [param now] a clock in milliseconds.
## Returns whether the fight moved on a frame.
func tick(packed: int, now: int) -> bool:
	_ticks += 1
	_correct()
	_compare_checksums()
	_review_delay()
	stalled = frame - _remote_last > max_prediction
	var wait := stalled or _is_ahead(now)
	if wait:
		_missed_buttons |= packed & InputCodec.BUTTONS
	else:
		_add_local_input(packed)
		_step()
	_send_inputs(now, wait)
	return not wait


## Handles a packet of this round.
func receive(packet: PackedByteArray, now: int) -> void:
	match packet[0]:
		Packet.INPUT:
			if packet.size() >= _HEADER_SIZE:
				_receive_inputs(packet, now)
		Packet.STATE:
			if not is_host:
				_receive_state(packet)


## How far each fighter was moved by corrections since the last call, in meters,
## from the new position to the old one.
func take_corrections() -> Array[Vector3]:
	var result := _corrections
	_corrections = [Vector3.ZERO, Vector3.ZERO]
	return result


## The connection in numbers, for the training overlay.
func debug_line() -> String:
	return "net  %d ms ±%d  delay %d  rollback %d of max %d  %.2f ms/frame  %d repaired%s" % [
			roundi(rtt), roundi(jitter), input_delay, last_rollback, max_prediction, _step_cost / 1000.0,
			desyncs, "  [stalled]" if stalled else ""]


## The newest frame that is final on this device: simulated, with every input known.
func confirmed_frame() -> int:
	return mini(_remote_last + 1, frame - 1)


## The state at the start of [param at], one of the last [constant HISTORY] frames.
func snapshot(at: int) -> Array:
	return _snapshots[at & _MASK]


#region Simulation

func _step() -> void:
	_snapshots[frame & _MASK] = simulation.save_state()
	_simulate(frame)
	frame += 1


func _simulate(at: int) -> void:
	var predicted := _remote[mini(at, _remote_last) & _MASK] if _remote_last >= 0 else InputCodec.NEUTRAL
	_used[at & _MASK] = predicted
	(simulation.fighters[local_index].controller as NetController).packed = _local[at & _MASK]
	(simulation.fighters[1 - local_index].controller as NetController).packed = predicted
	simulation.step()


func _correct() -> void:
	if _first_wrong < frame:
		_replay_from(_first_wrong)
	_first_wrong = _NEVER


## Goes back to the start of frame [param from] and simulates up to now again.
func _replay_from(from: int) -> void:
	var started := Time.get_ticks_usec()
	var before := _positions()
	simulation.load_state(_snapshots[from & _MASK])
	for at in range(from, frame):
		if at > from:
			_snapshots[at & _MASK] = simulation.save_state()
		_simulate(at)
	var after := _positions()
	for i in before.size():
		_corrections[i] += before[i] - after[i]
	last_rollback = frame - from
	rollbacks += 1
	var cost := float(Time.get_ticks_usec() - started) / last_rollback
	_step_cost = cost if _step_cost == 0.0 else lerpf(_step_cost, cost, 0.05)
	max_prediction = clampi(int(_ROLLBACK_BUDGET / maxf(_step_cost, 1.0)), _MIN_PREDICTION, MAX_PREDICTION)


func _positions() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for fighter in simulation.fighters:
		result.append(fighter.global_position)
	return result

#endregion


#region Local input and pacing

## Schedules the input [member input_delay] frames ahead. After the delay grew,
## it fills two frames; after it shrank, it only adds its buttons to the next one.
func _add_local_input(packed: int) -> void:
	var target := frame + input_delay
	if _local_last >= target:
		_missed_buttons |= packed & InputCodec.BUTTONS
		return
	packed |= _missed_buttons
	_missed_buttons = 0
	if _local_last < 0 or _local[_local_last & _MASK] != packed:
		_last_change_tick = _ticks
	while _local_last < target:
		_local_last += 1
		_local[_local_last & _MASK] = packed


## Fits the input delay to the connection: up quickly, down after a calm while.
func _review_delay() -> void:
	if _ticks % _DELAY_REVIEW_TICKS != 0 or rtt == 0.0:
		return
	var comfortable := mini(_COMFORTABLE_ROLLBACK, max_prediction - 4)
	var latency := (rtt * 0.5 + jitter) / FRAME_MS + 1.0
	var wanted := clampi(ceili(latency) - comfortable, MIN_DELAY, MAX_DELAY)
	_calm_reviews = _calm_reviews + 1 if wanted < input_delay else 0
	if wanted > input_delay:
		input_delay += 1
	elif _calm_reviews >= 6:
		input_delay -= 1
		_calm_reviews = 0


## Whether to skip this tick so the other device can catch up.
func _is_ahead(now: int) -> bool:
	if _remote_frame_at < 0:
		return false
	var since := minf(now - _remote_frame_at, 250.0) / FRAME_MS
	_advantage = lerpf(_advantage, frame - _remote_frame - since, 0.08)
	var ahead := (_advantage - _remote_advantage) * 0.5
	if ahead < 1.0 or _ticks < _next_wait_tick:
		return false
	_next_wait_tick = _ticks + clampi(roundi(24.0 / ahead), 4, 24)
	_advantage -= 1.0
	return true

#endregion


#region Packets

# INPUT, little endian: kind u8, round u8, frame u32, advantage s8 (quarter
# frames), stamp u16 (sender's clock in ms), echoed stamp u16, ms the echoed
# packet waited u16 (0xffff: nothing to echo), next input frame wanted u32,
# checksum frame u32, checksum u32, first input frame u32, number of runs u8;
# then per run its length u8 and input u24.
func _send_inputs(now: int, waiting: bool) -> void:
	# A changed input goes out at once and is repeated on the next two ticks. While
	# nothing changes every other packet is left out, and more while waiting.
	var due := 4 if stalled else 2
	if _ticks - _last_sent_tick < due and (waiting or _ticks - _last_change_tick > 2):
		return
	_last_sent_tick = _ticks

	var runs := PackedInt32Array()
	var first := clampi(_remote_ack, maxi(_local_last - HISTORY + 1, 0), _local_last + 1)
	for at in range(first, _local_last + 1):
		var value := _local[at & _MASK]
		var last := runs.size() - 1
		if last > 0 and runs[last] == value and runs[last - 1] < 255:
			runs[last - 1] += 1
		else:
			runs.append(1)
			runs.append(value)

	var packet := PackedByteArray()
	packet.resize(_HEADER_SIZE + runs.size() * 2)
	packet[0] = Packet.INPUT
	packet[1] = round_id
	packet.encode_u32(2, frame)
	packet.encode_s8(6, clampi(roundi(_advantage * 4.0), -127, 127))
	packet.encode_u16(7, now & 0xffff)
	packet.encode_u16(9, _echo_stamp)
	packet.encode_u16(11, mini(now - _remote_frame_at, 0xfffe) if _remote_frame_at >= 0 else 0xffff)
	packet.encode_u32(13, _remote_last + 1)
	packet.encode_u32(17, _last_check)
	packet.encode_u32(21, _checksums.get(_last_check, 0))
	packet.encode_u32(25, first)
	packet[29] = runs.size() >> 1
	for i in range(0, runs.size(), 2):
		packet.encode_u32(_HEADER_SIZE + i * 2, runs[i] | runs[i + 1] << 8)
	send.call(packet)


func _receive_inputs(packet: PackedByteArray, now: int) -> void:
	# Late packets still bring inputs, but say nothing new about the clocks.
	var stamp := packet.decode_u16(7)
	if _remote_frame_at < 0 or _stamp_after(stamp, _echo_stamp):
		var waited := packet.decode_u16(11)
		if waited != 0xffff:
			_measure_rtt(((now - packet.decode_u16(9)) & 0xffff) - waited)
		if _remote_frame_at < 0:
			_advantage = float(frame - packet.decode_u32(2))
		_echo_stamp = stamp
		_remote_frame = packet.decode_u32(2)
		_remote_frame_at = now
		_remote_advantage = packet.decode_s8(6) * 0.25
	_remote_ack = maxi(_remote_ack, mini(packet.decode_u32(13), _local_last + 1))
	_remote_check = Vector2i(packet.decode_u32(17), packet.decode_u32(21))

	var at := packet.decode_u32(25)
	var end := mini(_HEADER_SIZE + packet[29] * 4, packet.size() - 3)
	for offset in range(_HEADER_SIZE, end, 4):
		var run := packet.decode_u32(offset)
		var value := run >> 8
		for i in run & 0xff:
			if at == _remote_last + 1 and at < frame + HISTORY / 2:
				_remote_last = at
				_remote[at & _MASK] = value
				if at < frame and _used[at & _MASK] != value:
					_first_wrong = mini(_first_wrong, at)
			at += 1


func _measure_rtt(sample: int) -> void:
	if sample < 0 or sample > 10000:
		return
	if rtt == 0.0:
		rtt = maxf(sample, 0.1)
		jitter = sample * 0.1
		return
	jitter = lerpf(jitter, absf(sample - rtt), 0.1)
	rtt = maxf(lerpf(rtt, sample, 0.1), 0.1)


static func _stamp_after(a: int, b: int) -> bool:
	var ahead := (a - b) & 0xffff
	return ahead > 0 and ahead < 0x8000

#endregion


#region Checksums and repair

func _compare_checksums() -> void:
	while _last_check + CHECK_INTERVAL <= confirmed_frame():
		_last_check += CHECK_INTERVAL
		_checksums[_last_check] = FightSimulation.checksum(snapshot(_last_check))
		_checksums.erase(_last_check - HISTORY)
	if not is_host or _remote_check.x <= _state_frame or not _checksums.has(_remote_check.x):
		return
	if _checksums[_remote_check.x] == _remote_check.y & 0xffffffff:
		_remote_check.x = -1
		return
	desyncs += 1
	_send_state()


# STATE: kind u8, round u8, frame u32, the host's input before that frame u32,
# size u32, then the snapshot (var_to_bytes), compressed. If it gets lost, the
# checksums after that frame differ too, which sends the next one.
func _send_state() -> void:
	_state_frame = confirmed_frame()
	var data := var_to_bytes(snapshot(_state_frame))
	var packet := PackedByteArray()
	packet.resize(14)
	packet[0] = Packet.STATE
	packet[1] = round_id
	packet.encode_u32(2, _state_frame)
	packet.encode_u32(6, _local[(_state_frame - 1) & _MASK])
	packet.encode_u32(10, data.size())
	packet.append_array(data.compress(FileAccess.COMPRESSION_DEFLATE))
	send.call(packet)


func _receive_state(packet: PackedByteArray) -> void:
	if packet.size() < 15:
		return
	var at := packet.decode_u32(2)
	var size := packet.decode_u32(10)
	if at <= _state_frame or at <= frame - HISTORY or size > 1 << 16:
		return
	var state: Variant = bytes_to_var(packet.slice(14).decompress(size, FileAccess.COMPRESSION_DEFLATE))
	if not _is_snapshot(state):
		return
	_state_frame = at
	if at > _remote_last:
		_remote_last = at - 1
		_remote[_remote_last & _MASK] = packet.decode_u32(6)
	_snapshots[at & _MASK] = state
	# Later checksums have to come from the repaired frames.
	_last_check = (at - 1) / CHECK_INTERVAL * CHECK_INTERVAL
	if at < frame:
		_replay_from(at)
	else:
		# This device is behind the last common frame: continue from there.
		simulation.load_state(state)
		frame = at
		while _local_last < at:
			_local_last += 1
			_local[_local_last & _MASK] = InputCodec.NEUTRAL
	_first_wrong = _NEVER


## Whether [param state] looks like [method FightSimulation.save_state]'s result.
func _is_snapshot(state: Variant) -> bool:
	var own := simulation.save_state()
	if not state is Array or (state as Array).size() != own.size():
		return false
	for i in own.size():
		var fighter: Variant = state[i]
		if not fighter is Array or (fighter as Array).size() != (own[i] as Array).size():
			return false
		for j in (own[i] as Array).size():
			if typeof(fighter[j]) != typeof(own[i][j]):
				return false
	return true

#endregion
