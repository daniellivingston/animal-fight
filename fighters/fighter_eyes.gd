class_name FighterEyes
extends BoneAttachment3D
## Eyelids: a small dome over each painted eye, in the colours of the fur around it
## and lit like the rest of the body, that closes from above and a little from below.
## A child of the head bone. Its animal decides how far they're closed.

const _SHADER := preload("res://fighters/eyelid.gdshader")
## Numbers per eye in [member KeyframedFighterModel.eyes], and colours in
## [member KeyframedFighterModel.lids].
const VALUES := 7
const COLORS := 8
## How much of the way eyelids move per frame.
const _SPEED := 0.4
const _RINGS := 6
const _SIDES := 16
## The dome reaches this far around the eye, and stands off it by this share.
const _REACH := deg_to_rad(88.0)
const _THICK := 1.10

## From 0 (open) to 1 (closed).
var closed := 0.0

var _material := ShaderMaterial.new()
var _lids: Array[MeshInstance3D] = []


## [param eyes]: for each eye its center from the head bone's joint in meters, its
## radius, and the direction it looks. [param colors]: the fur around each, from above.
func _init(eyes: PackedFloat32Array, colors: PackedColorArray) -> void:
	_material.shader = _SHADER
	for i in eyes.size() / VALUES:
		var k := i * VALUES
		var lid := MeshInstance3D.new()
		lid.mesh = _dome(eyes[k + 3] * _THICK, Vector3(eyes[k + 4], eyes[k + 5], eyes[k + 6]).normalized(), colors.slice(i * COLORS, (i + 1) * COLORS))
		lid.position = Vector3(eyes[k], eyes[k + 1], eyes[k + 2])
		lid.material_override = _material
		lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lid.visible = false
		add_child(lid)
		_lids.append(lid)


## Closes the eyes as far as [param amount], or opens them. Once per picture.
func close(amount: float) -> void:
	if closed == amount:
		return
	closed = move_toward(closed, amount, _SPEED)
	_material.set_shader_parameter(&"closed", closed)
	for lid in _lids:
		lid.visible = closed > 0.0


static func _dome(radius: float, look: Vector3, colors: PackedColorArray) -> ArrayMesh:
	var up := (Vector3.UP - look * look.y).normalized()
	var side := up.cross(look)
	var middle := Color.BLACK
	for color in colors:
		middle += color / COLORS
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in _RINGS + 1:
		var tilt := _REACH * ring / _RINGS
		for k in _SIDES:
			var angle := TAU * k / _SIDES
			var flat := Vector2(sin(angle), cos(angle)) * sin(tilt)
			var way := look * cos(tilt) + side * flat.x + up * flat.y
			var at := float(k) * COLORS / _SIDES
			var rim := colors[int(at)].lerp(colors[(int(at) + 1) % COLORS], fposmod(at, 1.0))
			surface.set_color(middle.lerp(rim, float(ring) / _RINGS))
			surface.set_uv(flat)
			surface.set_normal(way)
			surface.add_vertex(way * radius)
	for ring in _RINGS:
		for k in _SIDES:
			var a := ring * _SIDES + k
			var b := ring * _SIDES + (k + 1) % _SIDES
			for corner: int in [a, a + _SIDES, b, b, a + _SIDES, b + _SIDES]:
				surface.add_index(corner)
	return surface.commit()
