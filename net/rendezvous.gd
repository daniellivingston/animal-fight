class_name Rendezvous
extends RefCounted
## Where the players of a room code meet before they're connected: exchanges
## short sealed messages between host and guest through public MQTT brokers, all
## at once, so it works as long as one of them does.
##
## Messages can get lost or arrive twice (from two brokers, those are dropped)
## or late. [OnlineSession] repeats what matters.

const _REMEMBERED := 64

var room: RoomCode

var _clients: Array[MqttClient] = []
var _peer_topic := ""
var _seen: Array[PackedByteArray] = []
var _opened_at := -1


## Enters [param p_room] as its host or as a guest.
func _init(p_room: RoomCode, is_host: bool) -> void:
	room = p_room
	_peer_topic = room.topic + ("/guest" if is_host else "/host")
	for url in NetConfig.brokers():
		_clients.append(MqttClient.new(url, room.topic + ("/host" if is_host else "/guest")))


## Number of brokers connected.
func connected() -> int:
	var count := 0
	for client in _clients:
		count += int(client.is_ready())
	return count


## Whether no broker could be reached for a while.
func is_unreachable(now: int) -> bool:
	return connected() == 0 and _opened_at >= 0 and now - _opened_at > 10000


## Runs the connections and returns the new messages.
func poll(now: int) -> Array[PackedByteArray]:
	if _opened_at < 0 or connected() > 0:
		_opened_at = now
	var messages: Array[PackedByteArray] = []
	for client in _clients:
		for sealed in client.poll(now):
			var id := sealed.slice(0, 16)
			if _seen.has(id):
				continue
			var message := room.open(sealed)
			if message.is_empty():
				continue
			_seen.append(id)
			if _seen.size() > _REMEMBERED:
				_seen.pop_front()
			messages.append(message)
	return messages


func send(message: PackedByteArray, now: int) -> void:
	var sealed := room.seal(message)
	for client in _clients:
		client.publish(_peer_topic, sealed, now)


func close() -> void:
	for client in _clients:
		client.close()
