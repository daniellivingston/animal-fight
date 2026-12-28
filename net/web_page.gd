class_name WebPage
## The browser page around the Web build: its address (room links), sharing and
## text prompts. Everything does nothing, or returns "", on other platforms.

const _ROOM_KEY := "room="
## Where the tab notes that the room in its address is its own.
const _HOST_KEY := "animal-fight-host"


static func is_web() -> bool:
	return OS.has_feature("web")


## The room code in the page's address (…#room=CODE), or "".
static func room_code() -> String:
	var text := _eval_string("window.location.hash").trim_prefix("#")
	return text.trim_prefix(_ROOM_KEY).uri_decode() if text.begins_with(_ROOM_KEY) else ""


## Whether this tab opened the room in its address, before it was reloaded.
## Not part of the address, because people share that.
static func hosted_room() -> bool:
	var code := room_code()
	return not code.is_empty() and _eval_string("window.sessionStorage.getItem('%s') || ''" % _HOST_KEY) == code


## Puts [param code] in the page's address, so that reloading the page (phones do
## that to tabs in the background) leads back to the room. "" removes it.
static func remember_room(code: String, is_host: bool) -> void:
	if not is_web():
		return
	var target := "'#%s%s'" % [_ROOM_KEY, code.uri_encode()] if not code.is_empty() \
			else "window.location.pathname + window.location.search"
	JavaScriptBridge.eval("window.history.replaceState(null, '', %s); window.sessionStorage.setItem('%s', '%s')" % [
			target, _HOST_KEY, code.uri_encode() if is_host else ""], true)


## A link that opens the game and joins room [param code], or "" outside the browser.
static func room_link(code: String) -> String:
	if not is_web():
		return ""
	return _eval_string("window.location.origin + window.location.pathname") + "#" + _ROOM_KEY + code


## Value of [param key] in the page's query string, or "".
static func query(key: String) -> String:
	return _eval_string("new URLSearchParams(window.location.search).get(%s) || ''" % JSON.stringify(key))


## Copies [param text]. If the browser doesn't allow it, shows the text in a
## dialog to copy it from.
static func copy(text: String) -> void:
	JavaScriptBridge.eval("""(function(text) {
		var fallback = function() { window.prompt('Copy this:', text); };
		if (navigator.clipboard) navigator.clipboard.writeText(text).catch(fallback); else fallback();
	})(%s)""" % JSON.stringify(text), true)


static func can_share() -> bool:
	return is_web() and bool(JavaScriptBridge.eval("!!navigator.share", true))


## Opens the system's share sheet with [param text]. Check [method can_share] first.
static func share(text: String) -> void:
	JavaScriptBridge.eval("navigator.share({text: %s}).catch(function() {})" % JSON.stringify(text), true)


## Asks for a line of text with the browser's own dialog, where phones can type
## and paste (their keyboard doesn't open for the game's text fields).
static func prompt(message: String, value: String = "") -> String:
	return _eval_string("window.prompt(%s, %s) || ''" % [JSON.stringify(message), JSON.stringify(value)])


static func _hash_value(key: String) -> String:
	var text := _eval_string("window.location.hash").trim_prefix("#")
	return text.trim_prefix(key).uri_decode() if text.begins_with(key) else ""


static func _eval_string(code: String) -> String:
	if not is_web():
		return ""
	var result: Variant = JavaScriptBridge.eval(code, true)
	return result if result is String else ""
