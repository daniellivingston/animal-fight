class_name RtcLink
extends NetLink
## A WebRTC data channel to the other player, set up for speed: unordered and
## never retransmitted. The two sides swap [ConnectionInfo]s ([member local] and
## [method set_remote]) by some other way to open it.
##
## In the browser this is the browser's WebRTC. Other platforms need the
## webrtc-native extension (tools/get_webrtc_native.sh).

## More than this waiting to be sent means the connection is congested. Newer
## packets repeat the old ones, so sending more would only add delay.
const _MAX_BUFFERED := 4096

## Time between retries (ms). Chromium forgets an address after about 30 s and
## takes any number of retries; libdatachannel tries each for 39.5 s.
const _RETRY_WEB := 3000
const _RETRY_NATIVE := 30000

## This side's description, growing as candidates are found. Null until ready.
var local: ConnectionInfo
## Counts changes of [member local].
var revision := 0

var _peer := WebRTCPeerConnection.new()
var _channel: WebRTCDataChannel
var _remote: ConnectionInfo
var _remote_added := 0
var _early_candidates: PackedStringArray = []
var _retry_at := 0
var _retries := 0
var _failed := false


static func is_supported() -> bool:
	return OS.has_feature("web") or ClassDB.class_exists(&"WebRTCLibPeerConnection")


func _init() -> void:
	_peer.session_description_created.connect(_on_description)
	_peer.ice_candidate_created.connect(_on_candidate)
	_failed = _peer.initialize({"iceServers": NetConfig.ice_servers()}) != OK
	if not _failed:
		_channel = _peer.create_data_channel("fight", {"negotiated": true, "id": 1, "ordered": false, "maxRetransmits": 0})
		_failed = _channel == null
	if _channel:
		_channel.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY


## Starts a connection as the side that invites. [member local] follows.
func offer() -> void:
	if not _failed:
		_failed = _peer.create_offer() != OK


## Takes the other side's description. An offer makes this side answer
## ([member local] follows). Call it again when the other side sends more
## candidates. [param hold_candidates] keeps from connecting yet: a guest whose
## reply travels by chat calls [method keep_trying] once it has been made.
func set_remote(info: ConnectionInfo, hold_candidates: bool = false) -> void:
	if _failed:
		return
	if not _remote:
		_failed = _peer.set_remote_description(info.type_name(), info.to_sdp()) != OK
	_remote = info
	if not hold_candidates:
		while _remote_added < info.candidates.size():
			_add_candidate(_remote_added)
			_remote_added += 1


## Tries the other side's addresses again now and then. A person may take minutes
## to pass on the reply, but WebRTC gives up after a while, and routers only let
## the other side's packets in if this side sent some lately.
func keep_trying(now: int) -> void:
	if not _remote or now < _retry_at:
		return
	var web := OS.has_feature("web")
	_retry_at = now + (_RETRY_WEB if web else _RETRY_NATIVE)
	if web or _remote_added == 0:
		for i in _remote.candidates.size():
			_add_candidate(i)
		_remote_added = _remote.candidates.size()
		return
	# libdatachannel ignores a candidate it knows, so each retry gets a new
	# foundation, and takes 20 in all, so only public addresses are repeated. An
	# address nobody has (RFC 5737) keeps it waiting if there are none.
	_retries += 1
	var repeated := false
	for i in _remote.candidates.size():
		if _remote.candidates[i].kind == ConnectionInfo.PUBLIC:
			_peer.add_ice_candidate("0", 0, _remote.candidate_line(i, _retries * 100 + i))
			repeated = true
	if not repeated:
		_peer.add_ice_candidate("0", 0, "candidate:%d 1 udp 1 192.0.2.1 9 typ host" % (_retries * 100))


## Whether no more candidates will be found.
func is_gathered() -> bool:
	return local != null and _peer.get_gathering_state() == WebRTCPeerConnection.GATHERING_STATE_COMPLETE


func poll() -> void:
	if not _failed:
		_peer.poll()


func is_open() -> bool:
	return _channel != null and _channel.get_ready_state() == WebRTCDataChannel.STATE_OPEN


func is_dead() -> bool:
	if _failed:
		return true
	return _peer.get_connection_state() >= WebRTCPeerConnection.STATE_FAILED \
			or _channel.get_ready_state() >= WebRTCDataChannel.STATE_CLOSING


func send(packet: PackedByteArray) -> void:
	if is_open() and _channel.get_buffered_amount() < _MAX_BUFFERED:
		_channel.put_packet(packet)


func take_packets() -> Array[PackedByteArray]:
	var packets: Array[PackedByteArray] = []
	if _channel:
		while _channel.get_available_packet_count() > 0:
			packets.append(_channel.get_packet())
	return packets


func close() -> void:
	_failed = true
	if _channel:
		_channel.close()
	_peer.close()


func _on_description(type: String, sdp: String) -> void:
	_peer.set_local_description(type, sdp)
	local = ConnectionInfo.from_sdp(type, sdp)
	if not local:
		_failed = true
		return
	for line in _early_candidates:
		local.add_candidate(line)
	revision += 1


func _on_candidate(_media: String, _index: int, line: String) -> void:
	if not local:
		_early_candidates.append(line)
	elif local.add_candidate(line):
		revision += 1


func _add_candidate(index: int) -> void:
	_peer.add_ice_candidate("0", 0, _remote.candidate_line(index))
