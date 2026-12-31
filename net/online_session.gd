class_name OnlineSession
extends Node
## An online match against one other player, from finding each other to leaving:
## meets in a room by its code, opens the WebRTC connection, agrees on characters
## and rounds, runs the [RollbackSession], and reconnects when a phone changes
## networks.
##
## The host is player 1: it starts the rounds, and its copy of the fight counts.
## A round starts when both players want it. The room is the host's, and stays open
## when the guest leaves.
## [Match] supplies [member start_round] and reads
## [member rollback]. docs/netcode.md has the message flow.

signal status_changed
## The match is over. [param reason] is for the player, empty after leaving.
signal ended(reason: String)
## The fight can't go on, or the host's guest is gone, but the room is still open.
signal interrupted(reason: String)

enum Status {
	OFFLINE,
	## Host: the room is open, nobody has come yet.
	WAITING,
	## Guest: looking for the host of the room.
	SEARCHING,
	CONNECTING,
	## Both players are here, and no round has started yet.
	ROOM,
	PLAYING,
	## The connection broke; the fight is paused while a new one is made.
	RECONNECTING,
}

## Kinds of packets on the data channel besides [enum RollbackSession.Packet].
enum Packet { HELLO = 3, START = 4, BYE = 5 }
## Kinds of messages in the room (see [Rendezvous]).
enum Message { JOIN = 1, OFFER = 2, ANSWER = 3, FULL = 4 }

## Why a side says goodbye.
enum Goodbye { NONE = 0, LEFT = 1, VERSION = 2 }

const _MESSAGE_HEADER := 12
const _TOKEN_SIZE := 8
const _HELLO_SIZE := 16

## Times in milliseconds.
const _RESEND_MESSAGE := 1500
const _RESEND_PACKET := 200
const _ATTEMPT_TIMEOUT := 14000
const _SILENCE := 3000
const _HEALTHY := 500
const _GIVE_UP := 60000
const _GOODBYE_TIME := 250
## The other player's wish for a round counts this long after they last repeated it.
const _WISH_TIME := 1200

const REASON_VERSION := "You and the other player have different versions of the game. Reload or update it on both devices."
const REASON_FULL := "This room already has two players."
const REASON_LEFT := "The other player left."
const REASON_CLOSED := "The host closed the room."
const REASON_RESTARTED := "The other player had to restart the game."
const REASON_LOST := "Lost the connection to the other player."

## Creates the fighters of a round: called with the characters (roster indexes,
## host first) and the local player's index, returns the [FightSimulation].
var start_round: Callable
## [GameFingerprint] of this device's characters.
var fingerprint := 0

var status := Status.OFFLINE
var is_host := false
## The room's code, or "" while offline.
var room_code := ""
## Roster indexes of both players' characters, host first.
var characters: Array[int] = [0, 0]
## What the other player has chosen for the next round.
var other_character := 0
## The round's stage (index in [member Match.stages]), whether its hazard is on, and its
## rules. The host sets them; the guest hears them in the room and with the round.
var stage := 0
var hazards := true
var rules := MatchRules.new()
## Whether this player wants another round. It starts when the other one does too.
var wants_round := false
## The running round, or null.
var rollback: RollbackSession
## Attempts to connect that failed although both sides found each other. A few
## in a row mean that their networks don't allow direct connections.
var failed_attempts := 0

var _link: NetLink
## A connection being made while [member _link] is missing or broken.
var _pending: RtcLink
var _room: RoomCode
var _rendezvous: Rendezvous
var _token := PackedByteArray()
var _peer_token := PackedByteArray()
var _attempt := 0
var _attempt_at := 0
var _sent_revision := 0
var _message_at := -_RESEND_MESSAGE
var _packet_at := 0
var _heard_at := 0
## Since when packets have been coming in regularly.
var _healthy_since := 0
## When the host first said that the room is full, or -1.
var _full_since := -1
var _goodbye := Goodbye.NONE
var _goodbye_at := 0

var _character := 0
var _round := 0
## When the other player last said that they want a round, or -1.
var _wished_at := -1
## The guest plays the round the host started (kept by the host).
var _round_confirmed := false
## The other side has been heard on this connection. Somebody who had to restart the
## game doesn't know about the round, which their id tells.
var _greeted := false
var _peer_id := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Before Match, so a tick already has the packets that arrived for it.
	process_physics_priority = -10


#region Actions

## Opens a room and returns its code for the other player. Pass [param code] to
## open the same room again, after the game was restarted.
func host_room(character: int, code: String = "") -> String:
	_reset(true, character)
	_enter_room(code if RoomCode.is_valid(code) else RoomCode.generate())
	_set_status(Status.WAITING)
	return room_code


func join_room(code: String, character: int) -> void:
	_reset(false, character)
	_enter_room(code)
	_attempt = 1
	_set_status(Status.SEARCHING)


## This player wants a new round, with [param character]. It starts as soon as the
## other one wants it too.
func request_round(character: int) -> void:
	if status == Status.OFFLINE:
		return
	_character = character
	wants_round = true
	_packet_at = 0


## Takes the wish for a new round back, for example to choose another fighter first.
func withdraw_round() -> void:
	wants_round = false
	_packet_at = 0


## Shows the other player what this one has chosen for the next round.
func choose_character(character: int) -> void:
	_character = character
	_packet_at = 0


## Whether the other player is waiting for a new round.
func other_wants_round() -> bool:
	return _wished_at >= 0 and _now() - _wished_at < _WISH_TIME


## Ends the match. The other player is told, if the connection still works.
func leave() -> void:
	if status == Status.OFFLINE:
		return
	_stop("", Goodbye.LEFT)

#endregion


## Whether packets haven't come in for a moment.
func is_troubled() -> bool:
	return status == Status.RECONNECTING or status == Status.PLAYING and _now() - _heard_at > 1000


## Seconds until a lost connection ends the match.
func seconds_left() -> int:
	return maxi(ceili((_GIVE_UP - (_now() - _heard_at)) / 1000.0), 0)


## Whether no broker answers, so room codes don't work right now.
func is_room_unreachable() -> bool:
	return _rendezvous != null and _rendezvous.is_unreachable(_now())


func _physics_process(_delta: float) -> void:
	var now := _now()
	if _goodbye != Goodbye.NONE:
		_say_goodbye(now)
	if status == Status.OFFLINE:
		return
	_poll_links(now)
	if status == Status.OFFLINE:
		return
	if _rendezvous:
		for message in _rendezvous.poll(now):
			_receive_message(message, now)
			if status == Status.OFFLINE:
				return
		_send_messages(now)
	if _link:
		_send_packets(now)
		_watch_connection(now)


#region Room messages

func _enter_room(code: String) -> void:
	_room = RoomCode.new(code)
	room_code = _room.code
	_open_rendezvous()


func _open_rendezvous() -> void:
	if not _rendezvous:
		_rendezvous = Rendezvous.new(_room, is_host)


func _receive_message(message: PackedByteArray, now: int) -> void:
	if message.size() < _MESSAGE_HEADER:
		return
	var token := message.slice(4, _MESSAGE_HEADER)
	var attempt := message.decode_u16(2)
	if message[1] != NetConfig.PROTOCOL:
		# Leave the room open: someone with the right version may still come.
		if not is_host:
			_stop(REASON_VERSION)
		elif message[0] == Message.JOIN:
			_send_message(Message.FULL, token, attempt, PackedByteArray(), now)
		return
	match message[0]:
		Message.JOIN when is_host:
			_receive_join(token, attempt, now)
		Message.OFFER when not is_host:
			if token != _token or attempt != _attempt:
				return
			var offer := ConnectionInfo.from_bytes(message.slice(_MESSAGE_HEADER))
			if offer:
				if not _pending:
					_pending = RtcLink.new()
					_sent_revision = 0
					_set_status(Status.RECONNECTING if rollback else Status.CONNECTING)
				_pending.set_remote(offer)
		Message.ANSWER when is_host:
			if token != _peer_token or attempt != _attempt or not _pending:
				return
			var answer := ConnectionInfo.from_bytes(message.slice(_MESSAGE_HEADER))
			if answer:
				_pending.set_remote(answer)
		Message.FULL when not is_host:
			if token != _token or _link:
				return
			# A guest that restarted the game may still occupy its own place for a moment.
			if _full_since < 0:
				_full_since = now
			elif now - _full_since > _SILENCE + _RESEND_MESSAGE:
				_stop(REASON_FULL)


## A guest wants to connect: a new one, or the same one again with a new attempt.
## Whoever knows the code may take the place of a guest that is gone (phones
## drop pages in the background, and the reloaded page is a new guest).
func _receive_join(token: PackedByteArray, attempt: int, now: int) -> void:
	if token != _peer_token and _link and _link.is_open() and now - _heard_at < _SILENCE:
		_send_message(Message.FULL, token, attempt, PackedByteArray(), now)
		return
	if token != _peer_token or attempt != _attempt or not _pending:
		_peer_token = token
		_attempt = attempt
		_drop_pending()
		_pending = RtcLink.new()
		_pending.offer()
		_attempt_at = now
		_sent_revision = 0
		_set_status(Status.RECONNECTING if rollback else Status.CONNECTING)
	else:
		_sent_revision = 0


## Repeats this side's part until the connection is open.
func _send_messages(now: int) -> void:
	if is_host:
		if _pending and now - _attempt_at > _ATTEMPT_TIMEOUT + _RESEND_MESSAGE * 2:
			# The guest gave up on this attempt, or is gone.
			_drop_pending()
			failed_attempts += 1
			if not _link:
				_set_status(Status.WAITING)
		if _pending and _pending.local and _pending.revision != _sent_revision:
			_sent_revision = _pending.revision
			_send_message(Message.OFFER, _peer_token, _attempt, _pending.local.to_bytes(), now)
		return
	if _link and status != Status.RECONNECTING:
		return
	if _pending and (_pending.is_dead() or now - _attempt_at > _ATTEMPT_TIMEOUT):
		_drop_pending()
		_attempt += 1
		failed_attempts += 1
		_message_at = 0
	var fresh := _pending != null and _pending.revision != _sent_revision
	if not fresh and now - _message_at < _RESEND_MESSAGE or _rendezvous.connected() == 0:
		return
	_message_at = now
	if not _pending:
		_attempt_at = now
		_send_message(Message.JOIN, _token, _attempt, PackedByteArray(), now)
	elif _pending.local:
		_sent_revision = _pending.revision
		_send_message(Message.ANSWER, _token, _attempt, _pending.local.to_bytes(), now)


# Kind u8, protocol u8, attempt u16, the guest's token, then the ConnectionInfo.
func _send_message(kind: Message, token: PackedByteArray, attempt: int, data: PackedByteArray, now: int) -> void:
	var message := PackedByteArray([kind, NetConfig.PROTOCOL, attempt & 0xff, attempt >> 8 & 0xff])
	_rendezvous.send(message + token + data, now)

#endregion


#region Connection

func _poll_links(now: int) -> void:
	if _pending:
		_pending.poll()
		if _pending.is_open():
			if _link:
				_link.close()
			_link = _pending
			_pending = null
			_heard_at = now
			_packet_at = 0
			_full_since = -1
			_greeted = false
			failed_attempts = 0
			if rollback:
				_set_status(Status.PLAYING)
	if _link:
		_link.poll()
		for packet in _link.take_packets():
			_receive_packet(packet, now)
			# A goodbye leaves the others behind it unread.
			if not _link or status == Status.OFFLINE:
				return


## Notices a broken connection and arranges a new one, or gives up.
func _watch_connection(now: int) -> void:
	var silent := now - _heard_at
	var broken := silent > _SILENCE or _link.is_dead()
	if silent > _GIVE_UP:
		if is_host:
			_lose_guest(REASON_LOST)
		else:
			_stop(REASON_LOST)
	elif broken and not rollback:
		# Nothing to save: start over.
		_close_link()
		wants_round = false
		_wished_at = -1
		_attempt += 0 if is_host else 1
		_set_status(Status.WAITING if is_host else Status.SEARCHING)
	elif broken and status == Status.PLAYING:
		_set_status(Status.RECONNECTING)
		if not _rendezvous:
			_open_rendezvous()
			_attempt += 0 if is_host else 1
			_message_at = 0
	elif not broken and status == Status.RECONNECTING and now - _healthy_since > _HEALTHY:
		# The old connection came back by itself, before a new one was ready.
		_drop_pending()
		_attempt += 0 if is_host else 1
		_set_status(Status.PLAYING)
	elif not broken and status == Status.PLAYING and _rendezvous and silent < 500 and not _pending:
		_rendezvous.close()
		_rendezvous = null


func _receive_packet(packet: PackedByteArray, now: int) -> void:
	if packet.is_empty():
		return
	if now - _heard_at > _HEALTHY:
		_healthy_since = now
	_heard_at = now
	match packet[0]:
		RollbackSession.Packet.INPUT, RollbackSession.Packet.STATE:
			if rollback and packet.size() > 1 and packet[1] == _round:
				_round_confirmed = true
				_greeted = true
				rollback.receive(packet, now)
		Packet.HELLO when packet.size() >= _HELLO_SIZE:
			if packet[1] != NetConfig.PROTOCOL or packet.decode_u32(2) != fingerprint:
				_stop(REASON_VERSION, Goodbye.VERSION)
			else:
				_receive_hello(packet, now)
		Packet.START when not is_host and packet.size() >= 7:
			var ahead := (packet[1] - _round) & 0xff
			_greeted = true
			if not rollback or ahead > 0 and ahead < 128:
				characters = [packet[2], packet[3]]
				stage = packet[4]
				hazards = packet[5] != 0
				rules = MatchRules.from_byte(packet[6])
				_begin_round(packet[1])
		Packet.BYE:
			if packet.size() > 1 and packet[1] == Goodbye.VERSION:
				_stop(REASON_VERSION)
			elif is_host:
				_lose_guest(REASON_LEFT)
			else:
				_stop(REASON_CLOSED)


## What the other player has chosen, and whether they're ready.
func _receive_hello(packet: PackedByteArray, now: int) -> void:
	_greeted = true
	var id := packet.decode_u32(6)
	if id != _peer_id:
		_peer_id = id
		if rollback:
			_end_round()
			_set_status(Status.ROOM)
			interrupted.emit(REASON_RESTARTED)
	other_character = packet[10]
	if not is_host and _is_between_rounds():
		if not rollback:
			_round = packet[11]
		stage = packet[13]
		hazards = packet[14] != 0
		rules = MatchRules.from_byte(packet[15])
	# Late packets may still ask for the round that is on.
	_wished_at = now if packet[12] != 0 and packet[11] == _round else -1
	if not rollback:
		_set_status(Status.ROOM)


func _is_between_rounds() -> bool:
	return not rollback or rollback.simulation.is_over()


# HELLO: kind, protocol, fingerprint u32, the sender's id u32, character, round, whether they
# want another one after it, and the stage, hazards and rules (the host's count).
# START: kind, round, both characters, stage, hazards, rules.
func _send_packets(now: int) -> void:
	if is_host and wants_round and other_wants_round():
		characters = [_character, other_character]
		_begin_round(_round + 1)
	if now - _packet_at < _RESEND_PACKET or not _link.is_open():
		return
	_packet_at = now
	if is_host and rollback and not _round_confirmed and _greeted:
		_link.send(PackedByteArray([Packet.START, _round, characters[0], characters[1], stage, int(hazards), rules.to_byte()]))
	elif not _greeted or wants_round or _is_between_rounds():
		var hello := PackedByteArray([Packet.HELLO, NetConfig.PROTOCOL, 0, 0, 0, 0])
		hello.encode_u32(2, fingerprint)
		_link.send(hello + _token.slice(0, 4) + PackedByteArray([_character, _round, int(wants_round), stage, int(hazards), rules.to_byte()]))


func _begin_round(number: int) -> void:
	_round = number & 0xff
	_round_confirmed = false
	wants_round = false
	_wished_at = -1
	_packet_at = 0
	var simulation: FightSimulation = start_round.call(characters, 0 if is_host else 1)
	rollback = RollbackSession.new(simulation, 0 if is_host else 1, _round, func(packet: PackedByteArray) -> void:
		if _link:
			_link.send(packet))
	_set_status(Status.PLAYING)


## Back to the room.
func _end_round() -> void:
	rollback = null
	wants_round = false
	_wished_at = -1
	_open_rendezvous()


## Host: the guest is gone. The room waits for the next one.
func _lose_guest(reason: String) -> void:
	_drop_pending()
	_close_link()
	_end_round()
	_peer_token = PackedByteArray()
	_peer_id = 0
	_set_status(Status.WAITING)
	interrupted.emit(reason)


## Goodbyes can get lost, so it says a few before closing the connection.
func _say_goodbye(now: int) -> void:
	_link.send(PackedByteArray([Packet.BYE, _goodbye]))
	_link.poll()
	if now - _goodbye_at > _GOODBYE_TIME:
		_close_link()


func _close_link() -> void:
	_goodbye = Goodbye.NONE
	if _link:
		_link.close()
		_link = null

#endregion


func _reset(host: bool, character: int) -> void:
	if status != Status.OFFLINE:
		_stop("")
	_close_link()
	is_host = host
	_character = character
	characters = [character, character]
	_token = OS.get_entropy(_TOKEN_SIZE)
	_peer_token = PackedByteArray()
	_attempt = 0
	_attempt_at = _now()
	_sent_revision = 0
	_message_at = 0
	_round = 0
	wants_round = false
	_wished_at = -1
	_round_confirmed = false
	_greeted = false
	_peer_id = 0
	_full_since = -1
	failed_attempts = 0


func _drop_pending() -> void:
	if _pending:
		_pending.close()
		_pending = null


func _stop(reason: String, goodbye: Goodbye = Goodbye.NONE) -> void:
	_drop_pending()
	if goodbye != Goodbye.NONE and _link and _link.is_open():
		_goodbye = goodbye
		_goodbye_at = _now()
	else:
		_close_link()
	if _rendezvous:
		_rendezvous.close()
		_rendezvous = null
	_room = null
	room_code = ""
	rollback = null
	_set_status(Status.OFFLINE)
	ended.emit(reason)


func _set_status(value: Status) -> void:
	if status != value:
		status = value
		status_changed.emit()


static func _now() -> int:
	return Time.get_ticks_msec()
