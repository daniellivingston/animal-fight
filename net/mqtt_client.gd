class_name MqttClient
extends RefCounted
## The little of MQTT 3.1.1 that room codes need, over a WebSocket: subscribe to
## one topic and publish small messages (QoS 0). Reconnects by itself.

const _KEEP_ALIVE_SECONDS := 30
const _CONNECT_TIMEOUT := 8000
const _RETRY_MIN := 1000
const _RETRY_MAX := 15000
const _MAX_PACKET := 1 << 16

enum _Type { CONNECT = 1, CONNACK = 2, PUBLISH = 3, SUBSCRIBE = 8, SUBACK = 9, PINGREQ = 12 }

var _url := ""
var _topic := ""
var _socket: WebSocketPeer
var _buffer := PackedByteArray()
var _greeted := false
var _ready := false
var _started_at := 0
var _retry_at := 0
var _retry_delay := _RETRY_MIN
var _last_sent_at := 0


## Connects to the broker at [param url] and subscribes to [param topic].
func _init(url: String, topic: String) -> void:
	_url = url
	_topic = topic


## Whether messages can be published and received.
func is_ready() -> bool:
	return _ready


## Runs the connection. Returns the payloads that arrived on the topic.
func poll(now: int) -> Array[PackedByteArray]:
	if not _socket:
		if now >= _retry_at:
			_connect(now)
		return []
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_CLOSED:
			_give_up(now)
			return []
		WebSocketPeer.STATE_OPEN:
			if not _greeted:
				_greeted = true
				_send_connect(now)
			while _socket.get_available_packet_count() > 0:
				_buffer.append_array(_socket.get_packet())
	if not _ready and now - _started_at > _CONNECT_TIMEOUT or _buffer.size() > _MAX_PACKET:
		_give_up(now)
		return []
	if _ready and now - _last_sent_at > _KEEP_ALIVE_SECONDS * 500:
		_send(_Type.PINGREQ, 0, PackedByteArray(), now)
	return _read_packets(now)


func publish(topic: String, payload: PackedByteArray, now: int) -> void:
	if _ready:
		_send(_Type.PUBLISH, 0, _text(topic) + payload, now)


func close() -> void:
	if _socket:
		_socket.close()
	_socket = null
	_ready = false


func _connect(now: int) -> void:
	_socket = WebSocketPeer.new()
	_socket.supported_protocols = PackedStringArray(["mqtt"])
	_buffer.clear()
	_greeted = false
	_ready = false
	_started_at = now
	if _socket.connect_to_url(_url) != OK:
		_give_up(now)


func _give_up(now: int) -> void:
	close()
	_retry_at = now + _retry_delay
	_retry_delay = mini(_retry_delay * 2, _RETRY_MAX)


func _send_connect(now: int) -> void:
	# Protocol level 4, clean session.
	var body := _text("MQTT") + PackedByteArray([4, 2, 0, _KEEP_ALIVE_SECONDS])
	_send(_Type.CONNECT, 0, body + _text("af" + OS.get_entropy(8).hex_encode()), now)


func _read_packets(now: int) -> Array[PackedByteArray]:
	var messages: Array[PackedByteArray] = []
	while _buffer.size() >= 2:
		var length := 0
		var at := 1
		while true:
			if at >= _buffer.size() or at > 4:
				return messages
			length |= (_buffer[at] & 127) << 7 * (at - 1)
			at += 1
			if _buffer[at - 1] < 128:
				break
		if _buffer.size() < at + length:
			return messages
		var body := _buffer.slice(at, at + length)
		var type := _buffer[0] >> 4
		_buffer = _buffer.slice(at + length)
		match type:
			_Type.CONNACK:
				if body.size() < 2 or body[1] != 0:
					_give_up(now)
					return messages
				_send(_Type.SUBSCRIBE, 2, PackedByteArray([0, 1]) + _text(_topic) + PackedByteArray([0]), now)
			_Type.SUBACK:
				_ready = true
				_retry_delay = _RETRY_MIN
			_Type.PUBLISH:
				if body.size() >= 2:
					messages.append(body.slice(2 + (body[0] << 8 | body[1])))
	return messages


func _send(type: _Type, flags: int, body: PackedByteArray, now: int) -> void:
	var packet := PackedByteArray([type << 4 | flags])
	var length := body.size()
	while true:
		packet.append(length & 127 | (128 if length > 127 else 0))
		length >>= 7
		if length == 0:
			break
	packet.append_array(body)
	_socket.send(packet, WebSocketPeer.WRITE_MODE_BINARY)
	_last_sent_at = now


static func _text(value: String) -> PackedByteArray:
	var bytes := value.to_utf8_buffer()
	return PackedByteArray([bytes.size() >> 8, bytes.size() & 0xff]) + bytes
