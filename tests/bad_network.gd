extends RefCounted
## A simulated connection between two peers for the tests, on a virtual clock:
## packets arrive late, out of order, twice or not at all.

## One way, in milliseconds. Each packet takes between latency and latency + jitter.
var latency := 50.0
var jitter := 10.0
## Chance to lose a packet, and to lose the following ones too once one is lost.
var loss := 0.0
var burst := 0.0
var duplicates := 0.0
## Nothing gets through while the connection is cut.
var cut := false
var bytes_sent := 0
var packets_sent := 0

var _rng := RandomNumberGenerator.new()
var _in_flight: Array[Array] = [[], []]
var _losing := [false, false]


func _init(seed: int) -> void:
	_rng.seed = seed


func send(to: int, packet: PackedByteArray, now: float) -> void:
	bytes_sent += packet.size()
	packets_sent += 1
	_losing[to] = _rng.randf() < (burst if _losing[to] else loss)
	if cut or _losing[to]:
		return
	for i in 2 if _rng.randf() < duplicates else 1:
		_in_flight[to].append([now + latency + _rng.randf() * jitter, packet])


func take(to: int, now: float) -> Array[PackedByteArray]:
	var arrived: Array[PackedByteArray] = []
	var waiting: Array = []
	for entry: Array in _in_flight[to]:
		if entry[0] <= now:
			arrived.append(entry[1])
		else:
			waiting.append(entry)
	_in_flight[to] = waiting
	return arrived
