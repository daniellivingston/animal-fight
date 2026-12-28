class_name NetLink
extends RefCounted
## A connection to the other player that carries packets: small, possibly lost,
## late or out of order (everything above this copes with that). [RtcLink] is the
## real one; the tests use a simulated bad network.


## Runs the connection. Call once per frame, before [method take_packets].
func poll() -> void:
	pass


func is_open() -> bool:
	return false


## Whether the connection failed or was closed, and won't come back by itself.
func is_dead() -> bool:
	return false


## Sends [param packet] if there's room. Dropped while closed or congested: what
## matters is repeated in the next packets, and old packets must not pile up.
func send(_packet: PackedByteArray) -> void:
	pass


## Everything received since the last call.
func take_packets() -> Array[PackedByteArray]:
	return []


func close() -> void:
	pass
