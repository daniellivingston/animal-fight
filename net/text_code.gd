class_name TextCode
## Bytes as text and back, several bits per character.

## For codes people read out, type and paste: no I, L, O or U.
const READABLE := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
## The characters of ICE credentials.
const ICE := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"


## Upper case, without spaces, dashes and line breaks, and with the letters
## [constant READABLE] leaves out read as the digits they look like.
static func clean(text: String) -> String:
	var result := ""
	for character in text.to_upper().replace("O", "0").replace("I", "1").replace("L", "1"):
		if READABLE.contains(character):
			result += character
	return result


static func encode(bytes: PackedByteArray, alphabet: String = READABLE) -> String:
	var bits := _bits(alphabet)
	var text := ""
	var buffer := 0
	var held := 0
	for byte in bytes:
		buffer = (buffer << 8 | byte) & 0xffffff
		held += 8
		while held >= bits:
			held -= bits
			text += alphabet[(buffer >> held) & (alphabet.length() - 1)]
	if held > 0:
		text += alphabet[(buffer << (bits - held)) & (alphabet.length() - 1)]
	return text


## Empty if [param text] has characters that aren't in [param alphabet]. With
## [param round_up], leftover bits get a byte of their own (to store text as bytes).
static func decode(text: String, alphabet: String = READABLE, round_up: bool = false) -> PackedByteArray:
	var bits := _bits(alphabet)
	var bytes := PackedByteArray()
	var buffer := 0
	var held := 0
	for character in text:
		var value := alphabet.find(character)
		if value < 0:
			return PackedByteArray()
		buffer = (buffer << bits | value) & 0xffffff
		held += bits
		if held >= 8:
			held -= 8
			bytes.append((buffer >> held) & 0xff)
	if round_up and held > 0:
		bytes.append((buffer << (8 - held)) & 0xff)
	return bytes


static func _bits(alphabet: String) -> int:
	return 6 if alphabet.length() == 64 else 5
