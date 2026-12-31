class_name TextCode
## ICE credentials as bytes and back, six bits per character.

const _ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
const _BITS := 6


static func encode(bytes: PackedByteArray) -> String:
	var text := ""
	var buffer := 0
	var held := 0
	for byte in bytes:
		buffer = (buffer << 8 | byte) & 0xffffff
		held += 8
		while held >= _BITS:
			held -= _BITS
			text += _ALPHABET[(buffer >> held) & 63]
	if held > 0:
		text += _ALPHABET[(buffer << (_BITS - held)) & 63]
	return text


## Leftover bits get a byte of their own. Empty if [param text] has other characters.
static func decode(text: String) -> PackedByteArray:
	var bytes := PackedByteArray()
	var buffer := 0
	var held := 0
	for character in text:
		var value := _ALPHABET.find(character)
		if value < 0:
			return PackedByteArray()
		buffer = (buffer << _BITS | value) & 0xffffff
		held += _BITS
		if held >= 8:
			held -= 8
			bytes.append((buffer >> held) & 0xff)
	if held > 0:
		bytes.append((buffer << (8 - held)) & 0xff)
	return bytes
