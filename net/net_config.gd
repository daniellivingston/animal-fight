class_name NetConfig
## Settings of online play: which public servers help two players find each
## other, and the version of the protocol. Nobody's server is involved in the
## fight itself. docs/netcode.md explains what each is for.

## Raise this when packets, room messages or simulation code change in a way
## that keeps two versions of the game from playing together. (Changed stats and
## moves are noticed without it, see [GameFingerprint].)
const PROTOCOL := 2

## Public MQTT brokers that pass on the few encrypted messages of a room code.
## They're free, need no account and make no promises, so every message goes
## through all of them and one is enough.
const BROKERS: Array[String] = [
	"wss://broker.emqx.io:8084/mqtt",
	"wss://broker.hivemq.com:8884/mqtt",
	"wss://test.mosquitto.org:8081/mqtt",
]

## STUN servers tell a device its public address. For players whose networks
## can't connect directly (two strict mobile carriers), add a TURN server, which
## relays the fight: [code]{"urls": ["turn:host:3478"], "username": "...",
## "credential": "..."}[/code]. No public ones are free to use.
const ICE_SERVERS: Array[Dictionary] = [
	{"urls": ["stun:stun.l.google.com:19302"]},
	{"urls": ["stun:stun.cloudflare.com:3478"]},
]

## Debug builds can use other brokers and no STUN, to test on one machine:
## [code]-- --broker=ws://127.0.0.1:9001[/code], or [code]?broker=...[/code] in the
## Web build's address.
const _BROKER_ARG := "--broker="

## The same for tests.
static var test_broker := ""


static func brokers() -> Array[String]:
	var override := _broker_override()
	return [override] if not override.is_empty() else BROKERS


static func ice_servers() -> Array[Dictionary]:
	return [] if not _broker_override().is_empty() else ICE_SERVERS


static func _broker_override() -> String:
	if not OS.is_debug_build() or not test_broker.is_empty():
		return test_broker
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(_BROKER_ARG):
			return arg.trim_prefix(_BROKER_ARG)
	return WebPage.query("broker")
