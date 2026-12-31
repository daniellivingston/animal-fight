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

## This side's description, growing as candidates are found. Null until ready.
var local: ConnectionInfo
## Counts changes of [member local].
var revision := 0

var _peer := WebRTCPeerConnection.new()
var _channel: WebRTCDataChannel
var _remote: ConnectionInfo
var _remote_added := 0
var _early_candidates: PackedStringArray = []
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
## candidates.
func set_remote(info: ConnectionInfo) -> void:
	if _failed:
		return
	if not _remote:
		_failed = _peer.set_remote_description(info.type_name(), info.to_sdp()) != OK
	_remote = info
	while _remote_added < info.candidates.size():
		_peer.add_ice_candidate("0", 0, info.candidate_line(_remote_added))
		_remote_added += 1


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
