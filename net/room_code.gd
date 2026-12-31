class_name RoomCode
extends RefCounted
## The short code two players share to find each other, and the keys made from it.
##
## Room messages contain the players' network addresses and pass through public
## brokers that anyone can listen to. So the code never leaves the devices: the
## topic, the encryption key and the authentication key are derived from it, slowly.
## Codes are short to be easy to pass on, so that only keeps out the curious.

const LENGTH := 6
## No I and O, which look like digits.
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ"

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
	code = clean(p_code)
	var line := "animal-fight room %s\n" % code
	var secret := line.repeat(_STRETCH_BYTES / line.length()).sha256_buffer()
	topic = "animal-fight/" + _derive(secret, "topic").hex_encode().left(32)
	_key = _derive(secret, "key")
	_mac_key = _derive(secret, "mac")


static func generate() -> String:
	var result := ""
	while result.length() < LENGTH:
		var byte := OS.get_entropy(1)[0]
		# The rest would make some letters likelier than others.
		if byte < 256 - 256 % LETTERS.length():
			result += LETTERS[byte % LETTERS.length()]
	return result


## Upper case, and only the letters that codes are made of.
static func clean(text: String) -> String:
	var result := ""
	for character in text.to_upper():
		if LETTERS.contains(character):
			result += character
	return result


static func is_valid(text: String) -> bool:
	return clean(text).length() == LENGTH


## The code in two groups, easier to read out: "KTM-RWP".
static func format(text: String) -> String:
	var cleaned := clean(text)
	return cleaned.left(LENGTH / 2) + "-" + cleaned.substr(LENGTH / 2) if cleaned.length() > LENGTH / 2 else cleaned


## The code in a pasted message, or else whatever could be the start of one.
static func find(text: String) -> String:
	var written := RegEx.create_from_string("(?i)\\b[%s]{3}-[%s]{3}\\b" % [LETTERS, LETTERS]).search(text)
	return clean(written.get_string() if written else text).left(LENGTH)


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
