class_name TinyBroker
extends RefCounted
## Just enough of an MQTT broker over WebSocket to test room codes on one machine.

var url := ""

var _server := TCPServer.new()
## Each client's socket and the topic it subscribed to.
var _clients: Array[Array] = []


func _init() -> void:
	for port in range(19001, 19050):
		if _server.listen(port, "127.0.0.1") == OK:
			url = "ws://127.0.0.1:%d/mqtt" % port
			return


func poll() -> void:
	while _server.is_connection_available():
		var socket := WebSocketPeer.new()
		socket.supported_protocols = PackedStringArray(["mqtt"])
		socket.accept_stream(_server.take_connection())
		_clients.append([socket, ""])
	for client in _clients.duplicate():
		var socket: WebSocketPeer = client[0]
		socket.poll()
		while socket.get_available_packet_count() > 0:
			_receive(client, socket.get_packet())
		if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			_clients.erase(client)


## Drops every connection and stops listening.
func stop() -> void:
	_server.stop()
	for client in _clients:
		(client[0] as WebSocketPeer).close()
	_clients.clear()


# One MQTT packet per WebSocket message, as MqttClient sends them.
func _receive(client: Array, packet: PackedByteArray) -> void:
	var body := packet.slice(2 if packet[1] < 128 else 3)
	match packet[0] >> 4:
		1:
			(client[0] as WebSocketPeer).send(PackedByteArray([0x20, 2, 0, 0]))
		8:
			client[1] = body.slice(4, 4 + body[3]).get_string_from_utf8()
			(client[0] as WebSocketPeer).send(PackedByteArray([0x90, 3, body[0], body[1], 0]))
		3:
			var topic := body.slice(2, 2 + body[1]).get_string_from_utf8()
			for other in _clients:
				if other[1] == topic:
					(other[0] as WebSocketPeer).send(packet)
