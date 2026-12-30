class_name OnlineBanner
extends CanvasLayer
## One line about the online match: the open room while
## training goes on, the ping, and why the fight stands still.

## Shorter pauses than this (ticks) aren't worth a message.
const _STALL_TICKS := 20
const _GOOD_PING := 120.0
const _BAD_PING := 250.0
const _ALERT := Color(1.0, 0.72, 0.35)

var _online: OnlineSession
var _label := Label.new()
var _stalled_ticks := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	visible = false
	_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	get_viewport().size_changed.connect(_place)
	_place()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 8)
	add_child(_label)


func _place() -> void:
	var screen := get_viewport().get_visible_rect().size
	_label.offset_top = 228.0 if screen.y > screen.x else 152.0


func setup(online: OnlineSession) -> void:
	_online = online


func _physics_process(_delta: float) -> void:
	visible = _online != null and _online.status != OnlineSession.Status.OFFLINE
	if not visible:
		return
	_stalled_ticks = _stalled_ticks + 1 if _online.rollback and _online.rollback.stalled else 0
	var alert := _online.is_troubled() or _stalled_ticks > _STALL_TICKS
	_label.text = _text(alert)
	_label.add_theme_font_size_override(&"font_size", 26 if alert else 18)
	_label.add_theme_color_override(&"font_color", _ALERT if alert else _ping_color())


func _text(alert: bool) -> String:
	match _online.status:
		OnlineSession.Status.WAITING:
			return "Room %s: waiting for the other player" % RoomCode.format(_online.room_code)
		OnlineSession.Status.SEARCHING:
			return "Looking for room %s…" % RoomCode.format(_online.room_code)
		OnlineSession.Status.EXCHANGING:
			return "Waiting for the other player's code"
		OnlineSession.Status.CONNECTING:
			return "Connecting…"
		OnlineSession.Status.RECONNECTING:
			return "Connection lost. Reconnecting… %d" % _online.seconds_left()
	if alert:
		return "Waiting for the other player…"
	return "%d ms" % roundi(_online.rollback.rtt) if _online.rollback.rtt > 0.0 else ""


func _ping_color() -> Color:
	if not _online.rollback:
		return Color.WHITE
	var badness := clampf(inverse_lerp(_GOOD_PING, _BAD_PING, _online.rollback.rtt), 0.0, 1.0)
	return Color(0.6, 1.0, 0.65).lerp(_ALERT, badness)
