class_name FighterDebugDraw
extends Node3D
## Training-mode shapes: the hurtbox pill (yellow, blue while intangible)
## and the active hitboxes (red), shown while [member DebugSettings.show_hitboxes] is on.

var _fighter: Fighter
var _hurtbox: MeshInstance3D
var _hitboxes: Array[MeshInstance3D] = []
var _hurt_material := shape_material(Color(1.0, 0.85, 0.2, 0.12))
var _intangible_material := shape_material(Color(0.4, 0.7, 1.0, 0.3))
var _hit_material := shape_material(Color(1.0, 0.1, 0.1, 0.5))


func setup(fighter: Fighter) -> void:
	_fighter = fighter
	_hurtbox = MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	_hurtbox.mesh = capsule
	_hurtbox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hurtbox)


func sync() -> void:
	visible = DebugSettings.show_hitboxes
	if not visible:
		return
	var feet := Units.point_to_units(_fighter.global_position)

	var hurt := _fighter.get_hurt_segment()
	var capsule := _hurtbox.mesh as CapsuleMesh
	var axis := (hurt[1] - hurt[0]) / Units.PER_METER
	capsule.radius = Units.to_meters(_fighter.get_hurt_radius())
	capsule.height = axis.length() + capsule.radius * 2.0
	var middle := ((hurt[0] + hurt[1]) * 0.5 - feet) / Units.PER_METER
	_hurtbox.position = Vector3(middle.x, middle.y, 0.0)
	_hurtbox.rotation.z = PI / 2.0 if absf(axis.x) > absf(axis.y) else 0.0
	_hurtbox.material_override = _intangible_material if _fighter.is_intangible() else _hurt_material

	var active := _fighter.get_active_hitboxes()
	while _hitboxes.size() < active.size():
		var sphere := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		sphere.mesh = mesh
		sphere.material_override = _hit_material
		sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sphere)
		_hitboxes.append(sphere)
	for i in _hitboxes.size():
		var sphere := _hitboxes[i]
		sphere.visible = i < active.size()
		if sphere.visible:
			var hitbox := active[i]
			var local := (hitbox.to - feet) / Units.PER_METER
			sphere.position = Vector3(local.x, local.y, 0.0)
			sphere.scale = Vector3.ONE * Units.to_meters(hitbox.data.radius)


## Drawn on top of everything (the hurtbox would z-fight with the body mesh otherwise).
static func shape_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.albedo_color = color
	return material
