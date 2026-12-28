class_name ConnectionInfo
extends RefCounted
## What one side has to tell the other to open a WebRTC connection: a session
## description (SDP) with its ICE candidates, cut down to what differs between
## connections. About 100 bytes instead of 1000, so that it fits in an invite
## code people can paste into a chat.

const _FORMAT := 1
const _MAX_CANDIDATES := 10
const _KINDS: Array[String] = ["host", "srflx", "prflx", "relay"]
## The [member Candidate.kind] of an address that a STUN server saw.
const PUBLIC := 1
## ICE type preferences (RFC 8445), in the order of [constant _KINDS].
const _PREFERENCES: Array[int] = [126, 100, 110, 0]
const _SETUPS: Array[String] = ["actpass", "active", "passive"]
const _FINGERPRINT_SIZE := 32

enum Address { IPV4, IPV6, MDNS }


## One network address the sender might be reachable at.
class Candidate:
	var kind := 0
	var address_type := Address.IPV4
	var address := PackedByteArray()
	var port := 0

	func equals(other: Candidate) -> bool:
		return kind == other.kind and address_type == other.address_type and address == other.address and port == other.port


var is_offer := true
var setup := 0
var ufrag := ""
var password := ""
var fingerprint := PackedByteArray()
var candidates: Array[Candidate] = []


## Reads the description WebRTC made. Returns null if it isn't a data channel's.
static func from_sdp(type: String, sdp: String) -> ConnectionInfo:
	var info := ConnectionInfo.new()
	info.is_offer = type == "offer"
	for line in sdp.split("\n"):
		line = line.strip_edges()
		if line.begins_with("a=ice-ufrag:"):
			info.ufrag = line.trim_prefix("a=ice-ufrag:")
		elif line.begins_with("a=ice-pwd:"):
			info.password = line.trim_prefix("a=ice-pwd:")
		elif line.begins_with("a=fingerprint:sha-256 "):
			info.fingerprint = line.trim_prefix("a=fingerprint:sha-256 ").replace(":", "").hex_decode()
		elif line.begins_with("a=setup:"):
			info.setup = maxi(_SETUPS.find(line.trim_prefix("a=setup:")), 0)
		elif line.begins_with("a=candidate:"):
			info.add_candidate(line.trim_prefix("a="))
	return info if info._is_complete() else null


func type_name() -> String:
	return "offer" if is_offer else "answer"


## The full description WebRTC wants, without candidates.
func to_sdp() -> String:
	var pairs: PackedStringArray = []
	for byte in fingerprint:
		pairs.append("%02X" % byte)
	return "\r\n".join([
		"v=0", "o=- %d 2 IN IP4 127.0.0.1" % (fingerprint.decode_u32(0) + 1), "s=-", "t=0 0",
		"a=group:BUNDLE 0", "a=msid-semantic: WMS",
		"m=application 9 UDP/DTLS/SCTP webrtc-datachannel", "c=IN IP4 0.0.0.0",
		"a=ice-ufrag:" + ufrag, "a=ice-pwd:" + password, "a=ice-options:trickle",
		"a=fingerprint:sha-256 " + ":".join(pairs), "a=setup:" + _SETUPS[setup],
		"a=mid:0", "a=sctp-port:5000", "a=max-message-size:262144", "",
	])


## Adds a candidate line ("candidate:… typ host"). Returns whether it was new and useful.
func add_candidate(line: String) -> bool:
	var words := line.split(" ", false)
	var type_at := words.find("typ")
	if words.size() < 8 or type_at < 0 or type_at + 1 >= words.size() or words[2].to_lower() != "udp":
		return false
	var candidate := Candidate.new()
	candidate.kind = _KINDS.find(words[type_at + 1])
	candidate.port = words[5].to_int()
	var address := words[4].to_lower()
	if address.ends_with(".local"):
		# Browsers hide local addresses behind a random name the local network can look up.
		candidate.address_type = Address.MDNS
		candidate.address = address.trim_suffix(".local").replace("-", "").hex_decode()
	elif address.contains(":"):
		candidate.address_type = Address.IPV6
		candidate.address = _parse_ipv6(address)
	else:
		candidate.address = _parse_ipv4(address)
	if candidate.kind < 0 or candidate.port <= 0 or candidate.address.size() != _address_size(candidate.address_type) \
			or address.begins_with("fe80") or candidates.size() >= _MAX_CANDIDATES:
		return false
	for known in candidates:
		if known.equals(candidate):
			return false
	candidates.append(candidate)
	return true


## Candidate [param index] as WebRTC wants it. [param foundation] tells
## repetitions of a candidate apart.
func candidate_line(index: int, foundation: int = index + 1) -> String:
	var candidate := candidates[index]
	var priority := _PREFERENCES[candidate.kind] << 24 | (65535 - index) << 8 | 255
	var line := "candidate:%d 1 udp %d %s %d typ %s" % [foundation, priority, _address_text(candidate), candidate.port, _KINDS[candidate.kind]]
	if candidate.kind > 0:
		# Firefox insists on a related address for these; nothing uses it.
		line += " raddr %s rport 0" % ("::" if candidate.address_type == Address.IPV6 else "0.0.0.0")
	return line


func to_bytes() -> PackedByteArray:
	var bytes := PackedByteArray([_FORMAT << 4 | setup << 1 | int(is_offer), ufrag.length(), password.length()])
	bytes.append_array(TextCode.decode(ufrag + password, TextCode.ICE, true))
	bytes.append_array(fingerprint)
	for candidate in candidates:
		bytes.append(candidate.kind << 4 | candidate.address_type)
		bytes.append(candidate.port >> 8)
		bytes.append(candidate.port & 0xff)
		bytes.append_array(candidate.address)
	return bytes


## Null if [param bytes] is damaged or from another version.
static func from_bytes(bytes: PackedByteArray) -> ConnectionInfo:
	if bytes.size() < 3 or bytes[0] >> 4 != _FORMAT:
		return null
	var info := ConnectionInfo.new()
	info.is_offer = bytes[0] & 1 == 1
	info.setup = mini((bytes[0] >> 1) & 3, _SETUPS.size() - 1)
	var letters := bytes[1] + bytes[2]
	var at := 3 + ceili(letters * 6 / 8.0)
	var credentials := TextCode.encode(bytes.slice(3, at), TextCode.ICE)
	info.ufrag = credentials.substr(0, bytes[1])
	info.password = credentials.substr(bytes[1], bytes[2])
	info.fingerprint = bytes.slice(at, at + _FINGERPRINT_SIZE)
	at += _FINGERPRINT_SIZE
	while at + 3 < bytes.size() and info.candidates.size() < _MAX_CANDIDATES:
		var candidate := Candidate.new()
		candidate.kind = mini(bytes[at] >> 4, _KINDS.size() - 1)
		candidate.address_type = mini(bytes[at] & 15, Address.MDNS) as Address
		candidate.port = bytes[at + 1] << 8 | bytes[at + 2]
		var size := _address_size(candidate.address_type)
		candidate.address = bytes.slice(at + 3, at + 3 + size)
		if candidate.address.size() != size:
			return null
		info.candidates.append(candidate)
		at += 3 + size
	return info if info._is_complete() else null


## An invite or reply code to paste: letters and digits, with a checksum.
func to_text() -> String:
	var bytes := to_bytes()
	return TextCode.encode(PackedByteArray([_check_byte(bytes)]) + bytes)


## Reads a pasted code. Null if it's incomplete or something else.
static func from_text(text: String) -> ConnectionInfo:
	var bytes := TextCode.decode(TextCode.clean(text))
	if bytes.size() < 2 or bytes[0] != _check_byte(bytes.slice(1)):
		return null
	return from_bytes(bytes.slice(1))


func _is_complete() -> bool:
	return ufrag.length() >= 4 and password.length() >= 22 and fingerprint.size() == _FINGERPRINT_SIZE


static func _check_byte(bytes: PackedByteArray) -> int:
	var sum := 0
	for byte in bytes:
		sum = (sum * 31 + byte + 7) % 251
	return sum


static func _address_size(type: Address) -> int:
	return 4 if type == Address.IPV4 else 16


static func _address_text(candidate: Candidate) -> String:
	var a := candidate.address
	match candidate.address_type:
		Address.IPV6:
			var groups: PackedStringArray = []
			for i in range(0, 16, 2):
				groups.append("%x" % (a[i] << 8 | a[i + 1]))
			return ":".join(groups)
		Address.MDNS:
			var text := a.hex_encode()
			return "%s-%s-%s-%s-%s.local" % [text.substr(0, 8), text.substr(8, 4), text.substr(12, 4), text.substr(16, 4), text.substr(20)]
	return "%d.%d.%d.%d" % [a[0], a[1], a[2], a[3]]


static func _parse_ipv4(text: String) -> PackedByteArray:
	var bytes := PackedByteArray()
	for part in text.split("."):
		if not part.is_valid_int() or part.to_int() > 255:
			return PackedByteArray()
		bytes.append(part.to_int())
	return bytes


static func _parse_ipv6(text: String) -> PackedByteArray:
	var halves := text.get_slice("%", 0).split("::")
	var sides: Array[PackedByteArray] = []
	for half in halves:
		var bytes := PackedByteArray()
		for group in half.split(":", false):
			if group.contains("."):
				bytes.append_array(_parse_ipv4(group))
			else:
				var value := group.hex_to_int()
				bytes.append((value >> 8) & 0xff)
				bytes.append(value & 0xff)
		sides.append(bytes)
	if sides.size() == 1:
		return sides[0]
	var middle := PackedByteArray()
	middle.resize(maxi(16 - sides[0].size() - sides[1].size(), 0))
	return sides[0] + middle + sides[1]
