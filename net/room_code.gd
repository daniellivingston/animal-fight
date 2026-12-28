class_name RoomCode
extends RefCounted
## The short code two players share to find each other, and the keys made from it.
##
## Room messages contain the players' network addresses and pass through public
## brokers that anyone can listen to. So the code never leaves the devices: the
## topic, the encryption key and the authentication key are derived from it,
## slowly enough that trying out all codes isn't worth it.

const LENGTH := 8

const _STRETCH_BYTES := 1 << 22
const _IV_SIZE := 16
const _MAC_SIZE := 16

var code := ""
## Names the room on the brokers.
var topic := ""

var _key: PackedByteArray
var _mac_key: PackedByteArray


## [param p_code] as typed by a player. Check [method is_valid] first.
func _init(p_code: String) -> void:
	code = TextCode.clean(p_code)
	var line := "animal-fight room %s\n" % code
	var secret := line.repeat(_STRETCH_BYTES / line.length()).sha256_buffer()
	topic = "animal-fight/" + _derive(secret, "topic").hex_encode().left(32)
	_key = _derive(secret, "key")
	_mac_key = _derive(secret, "mac")


static func generate() -> String:
	return TextCode.encode(OS.get_entropy(LENGTH * 5 / 8))


static func is_valid(text: String) -> bool:
	return TextCode.clean(text).length() == LENGTH


## The code in two groups, easier to read out: "7KQF-M2XA".
static func format(text: String) -> String:
	var cleaned := TextCode.clean(text)
	return cleaned.left(LENGTH / 2) + "-" + cleaned.substr(LENGTH / 2) if cleaned.length() > LENGTH / 2 else cleaned


## Encrypts and signs [param message] (AES-256-CBC, then HMAC-SHA256).
func seal(message: PackedByteArray) -> PackedByteArray:
	var padded := message.duplicate()
	var padding := 16 - message.size() % 16
	for i in padding:
		padded.append(padding)
	var iv := OS.get_entropy(_IV_SIZE)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _key, iv)
	var sealed := iv + aes.update(padded)
	aes.finish()
	sealed.append_array(_mac(sealed))
	return sealed


## The message in [param sealed], or empty if it wasn't sealed with this code.
func open(sealed: PackedByteArray) -> PackedByteArray:
	var body := sealed.size() - _IV_SIZE - _MAC_SIZE
	if body < 16 or body % 16 != 0:
		return PackedByteArray()
	var signed := sealed.slice(0, _IV_SIZE + body)
	if _mac(signed) != sealed.slice(_IV_SIZE + body):
		return PackedByteArray()
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, _key, sealed.slice(0, _IV_SIZE))
	var padded := aes.update(sealed.slice(_IV_SIZE, _IV_SIZE + body))
	aes.finish()
	return padded.slice(0, padded.size() - clampi(padded[-1], 1, 16))


func _mac(data: PackedByteArray) -> PackedByteArray:
	var inner := PackedByteArray()
	var outer := PackedByteArray()
	inner.resize(64)
	outer.resize(64)
	for i in 64:
		var byte := _mac_key[i] if i < _mac_key.size() else 0
		inner[i] = byte ^ 0x36
		outer[i] = byte ^ 0x5c
	return _sha256(outer + _sha256(inner + data)).slice(0, _MAC_SIZE)


static func _derive(secret: PackedByteArray, purpose: String) -> PackedByteArray:
	return _sha256(secret + purpose.to_utf8_buffer())


static func _sha256(data: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(data)
	return context.finish()
