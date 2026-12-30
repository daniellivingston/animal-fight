class_name ShieldBubble
extends MeshInstance3D
## The bubble around a fighter that blocks. It pops up with a wobble, dents where
## it's hit, cracks and trembles as it wears thin, and swells away when it's let go.
## Its size is the real size of the shield.

const _SHADER := preload("res://fighters/shield_bubble.gdshader")
## Per frame: how fast it goes when it's lowered.
const _FADE := 0.22

var _material := ShaderMaterial.new()
var _presence := 0.0
var _since := 0
var _hit_age := 99.0
var _radius := 1.0


func _ready() -> void:
	_material.shader = _SHADER
	material_override = _material
	visible = false


## Whose bubble it is.
func setup(fighter: Fighter) -> void:
	_material.set_shader_parameter(&"tint", Look.PLAYERS[(fighter.player_slot - 1) % Look.PLAYERS.size()])


## A hit landed on it, coming from [param side] (-1 or 1).
func struck(info: HitInfo, side: float) -> void:
	_hit_age = 0.0
	_material.set_shader_parameter(&"hit_from", Vector3(side, 0.25, 0.35))
	_material.set_shader_parameter(&"hit_force", clampf(0.35 + info.damage / 16.0, 0.0, 1.3))


## Once per frame.
func sync(fighter: Fighter) -> void:
	var up := fighter.is_shielding()
	if up:
		_since = _since + 1 if visible and _presence == 1.0 else 0
		_presence = 1.0
		_radius = Units.to_meters(fighter.stats.shield_radius * SmashFormulas.shield_scale(fighter.shield_hp))
	elif fighter.state is ShieldBreakState:
		# It didn't go, it burst.
		_presence = 0.0
	else:
		_presence = move_toward(_presence, 0.0, _FADE)
	visible = _presence > 0.0
	if not visible:
		_hit_age = 99.0
		return
	if fighter.hitlag_frames == 0 or _hit_age > 1.0:
		_hit_age += 1.0
	var swell := 1.0 + 0.30 * (1.0 - _presence)
	if up:
		swell -= 0.45 * exp(-_since / 2.6) * cos(_since * 0.9)
	scale = Vector3.ONE * _radius * swell
	position = fighter.visual_offset + Vector3(0.0, Units.to_meters(fighter.stats.height) * 0.5, 0.0)
	_material.set_shader_parameter(&"presence", _presence)
	_material.set_shader_parameter(&"clock", fighter.frame_count / 60.0)
	_material.set_shader_parameter(&"hit_age", _hit_age)
	_material.set_shader_parameter(&"wear", 1.0 - fighter.shield_hp / SmashFormulas.SHIELD_MAX)
