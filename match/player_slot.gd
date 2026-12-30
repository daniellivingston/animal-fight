class_name PlayerSlot
extends RefCounted
## Who controls one fighter in a match, and with which character.

## REMOTE is the other player of an online match, on their own device.
enum Kind { HUMAN, CPU, REMOTE }

var kind := Kind.HUMAN
## Index into Match.roster.
var character := 0
## Input Map slot for humans (1 or 2; see PlayerActions). Assigned by
## [method Match.apply_controllers] in slot order.
var input_slot := 1
## CPU difficulty 1-9 (Smash default: 3), or 10 for the hidden frame-perfect level.
var cpu_level := CpuController.DEFAULT_LEVEL
## How the CPU behaves in training (Smash's CPU modes). In a match it always fights.
var cpu_mode := CpuController.Mode.FIGHT
## DI of the training modes (STAND, SHIELD, JUMP).
var dummy_di := AiDi.Mode.NONE
## Shown in the HUD instead of the usual label ("You" and "Online" in online matches).
var tag := ""


func _init(p_kind: Kind = Kind.HUMAN, p_character: int = 0) -> void:
	kind = p_kind
	character = p_character


func is_cpu() -> bool:
	return kind == Kind.CPU


## The behaviour that counts, in [param training] or in a match.
func mode(training: bool) -> CpuController.Mode:
	return cpu_mode if training else CpuController.Mode.FIGHT


## "CPU 3", "Dummy" or "" for local humans, for the HUD.
func label(training: bool) -> String:
	if not tag.is_empty() or kind != Kind.CPU:
		return tag
	if mode(training) != CpuController.Mode.FIGHT:
		return "Dummy"
	return "CPU %d" % cpu_level


## Level colours from indigo (1) to red (9), as in Smash 4 and Ultimate.
static func level_color(level: int) -> Color:
	var t := clampf((level - 1) / 8.0, 0.0, 1.0)
	return Color(0.36, 0.3, 0.95).lerp(Color(0.95, 0.15, 0.2), t)


func color(training: bool) -> Color:
	if kind != Kind.CPU or mode(training) != CpuController.Mode.FIGHT:
		return Color(0.75, 0.78, 0.85)
	return level_color(cpu_level)


## Raises or lowers the CPU level by [param by], within what players can choose.
func step_level(by: int) -> void:
	# The frame-perfect debug level is only offered in debug builds.
	var top := CpuController.DEBUG_LEVEL if OS.is_debug_build() else CpuController.MAX_LEVEL
	cpu_level = clampi(cpu_level + by, 1, top)


func save(config: ConfigFile, section: String) -> void:
	config.set_value(section, "kind", kind)
	config.set_value(section, "cpu_level", cpu_level)
	config.set_value(section, "cpu_mode", cpu_mode)
	config.set_value(section, "dummy_di", dummy_di)


func load_from(config: ConfigFile, section: String) -> void:
	if not config.has_section(section):
		return
	kind = clampi(config.get_value(section, "kind", kind), 0, Kind.CPU) as Kind
	cpu_level = clampi(config.get_value(section, "cpu_level", cpu_level), 1, CpuController.DEBUG_LEVEL)
	cpu_mode = clampi(config.get_value(section, "cpu_mode", cpu_mode), 0, CpuController.Mode.size() - 1) as CpuController.Mode
	dummy_di = clampi(config.get_value(section, "dummy_di", dummy_di), 0, AiDi.Mode.size() - 1) as AiDi.Mode
