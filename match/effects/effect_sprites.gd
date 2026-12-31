class_name EffectSprites
extends MultiMeshInstance3D
## The painted bits that fly about in a fight: stars, dust, shards, splinters and
## what circles a dizzy animal's head. All of them are one draw call.
##
## [method toss] throws one that lives by itself; [method draw] shows one for this
## frame only, for whatever follows from the state of the fight. The camera looks
## straight at the stage, so sprites simply lie in the XY plane.

const CAPACITY := 256
const _SHADER := preload("res://match/effects/effect_sprites.gdshader")
const _ATLAS := preload("res://match/effects/effect_atlas.webp")
const _ATLAS_SIZE := 1024.0
## Numbers per sprite: a 3x4 transform, a colour, and its place in the atlas.
const _STRIDE := 20
## Where everything is in the atlas, in pixels. Printed by tools/concept_art/effects.py.
const TILES: Dictionary[StringName, Rect2] = {
	&"burst_a": Rect2(0, 0, 256, 256),
	&"burst_b": Rect2(256, 0, 256, 256),
	&"ring": Rect2(512, 0, 256, 256),
	&"splat": Rect2(768, 0, 256, 256),
	&"puff_a": Rect2(0, 256, 256, 256),
	&"puff_b": Rect2(256, 256, 256, 256),
	&"crack": Rect2(512, 256, 256, 256),
	&"crate_front": Rect2(0, 512, 320, 160),
	&"crate_back": Rect2(320, 512, 320, 160),
	&"lid": Rect2(640, 512, 192, 64),
	&"plank_a": Rect2(640, 578, 192, 44),
	&"plank_b": Rect2(640, 624, 192, 44),
	&"streak": Rect2(832, 512, 192, 48),
	&"star": Rect2(0, 672, 96, 96),
	&"twinkle": Rect2(96, 672, 96, 96),
	&"drop": Rect2(192, 672, 96, 96),
	&"shard_a": Rect2(288, 672, 96, 96),
	&"shard_b": Rect2(384, 672, 96, 96),
	&"balloon": Rect2(480, 672, 96, 96),
	&"heart": Rect2(576, 672, 96, 96),
	&"gorilla": Rect2(0, 768, 128, 128),
	&"tiger": Rect2(128, 768, 128, 128),
	&"puma": Rect2(256, 768, 128, 128),
	&"rhino": Rect2(384, 768, 128, 128),
	&"croc": Rect2(512, 768, 128, 128),
	&"wolverine": Rect2(640, 768, 128, 128),
	&"grizzly": Rect2(768, 768, 128, 128),
	&"chimp": Rect2(896, 768, 128, 128),
	&"kangaroo": Rect2(0, 896, 128, 128),
	&"cassowary": Rect2(128, 896, 128, 128),
	&"eagle": Rect2(256, 896, 128, 128),
	&"cobra": Rect2(384, 896, 128, 128),
	&"sammy": Rect2(512, 896, 128, 128),
	&"toast": Rect2(640, 896, 128, 128),
	&"gnocci": Rect2(768, 896, 128, 128),
	&"huss": Rect2(896, 896, 128, 128),
}


## One flying bit. [method EffectSprites.toss] fills in the usual; change the rest right after.
class Bit:
	var place: Rect2
	var at := Vector3.ZERO
	var velocity := Vector3.ZERO
	## How much of the speed is lost per second, and what pulls it down (m/s²).
	var drag := 0.0
	var gravity := 0.0
	var angle := 0.0
	var spin := 0.0
	## Points where it flies.
	var along := false
	## Added to that direction, for pictures that don't point right.
	var tilt := 0.0
	## Width and height in meters.
	var size := Vector2.ONE
	## Seconds of life, and how far in it is. Below 0 it's still waiting.
	var life := 0.5
	var age := 0.0
	## Seconds to pop up to full size, and the share of its life it spends shrinking.
	var rise := 0.05
	var fall := 0.4
	## Grows to this many times its size over its life.
	var growth := 1.0
	var color := Color.WHITE
	## Fades instead of shrinking.
	var fades := false
	## Turns over in the air like a scrap of paper: so many radians per second.
	var flutter := 0.0


	func later(seconds: float) -> Bit:
		age = -seconds
		return self


	func scale() -> float:
		var up := clampf(age / rise, 0.0, 1.0) if rise > 0.0 else 1.0
		# A little too far, then back: everything here is made of rubber.
		up = 1.0 + 2.2 * pow(up - 1.0, 3.0) + 1.2 * pow(up - 1.0, 2.0)
		var left := 1.0 if fades else clampf((life - age) / maxf(life * fall, 0.001), 0.0, 1.0)
		return maxf(up, 0.0) * sqrt(left) * lerpf(1.0, growth, sqrt(clampf(age / life, 0.0, 1.0)))


var _bits: Array[Bit] = []
var _stills := PackedFloat32Array()
var _once := PackedFloat32Array()
var _buffer := PackedFloat32Array()


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# They are everywhere: never culled, and drawn after what the moves show.
	custom_aabb = AABB(Vector3(-200.0, -200.0, -100.0), Vector3(400.0, 400.0, 200.0))
	var material := ShaderMaterial.new()
	material.shader = _SHADER
	material.set_shader_parameter(&"atlas", _ATLAS)
	material.render_priority = 2
	material_override = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	_buffer.resize(CAPACITY * _STRIDE)


## Throws a bit that lives for [param life] seconds.
func toss(tile: StringName, at: Vector3, velocity: Vector3, size: float, life: float, color := Color.WHITE) -> Bit:
	var bit := Bit.new()
	bit.place = TILES[tile]
	bit.at = at
	bit.velocity = velocity
	bit.size = Vector2(size, size * bit.place.size.y / bit.place.size.x)
	bit.life = life
	bit.color = color
	if _bits.size() >= CAPACITY:
		_bits.pop_front()
	_bits.append(bit)
	return bit


## Shows a bit until the next [method clear_stills]. [param size] is its width in meters.
func draw(tile: StringName, at: Vector3, size: float, angle := 0.0, color := Color.WHITE, stretch := 1.0) -> void:
	var place := TILES[tile]
	_put(_stills, _stills.size(), place, at, Vector2(size, size * stretch * place.size.y / place.size.x), angle, color)


## Shows a bit in the next picture only, for whoever draws in [code]_process[/code].
func draw_now(tile: StringName, at: Vector3, size: float, angle := 0.0, color := Color.WHITE) -> void:
	var place := TILES[tile]
	_put(_once, _once.size(), place, at, Vector2(size, size * place.size.y / place.size.x), angle, color)


## Forgets what [method draw] showed. Before drawing a new frame.
func clear_stills() -> void:
	_stills.clear()


## Forgets everything (a new fight).
func clear() -> void:
	_bits.clear()
	_stills.clear()
	_once.clear()


## How many are in the picture or on their way.
func count() -> int:
	return _bits.size() + _stills.size() / _STRIDE


func _process(delta: float) -> void:
	var shown := 0
	_buffer.resize(0)
	_buffer.append_array(_once)
	_once.clear()
	_buffer.append_array(_stills.slice(0, CAPACITY * _STRIDE - _buffer.size()))
	shown = _buffer.size() / _STRIDE
	for i in range(_bits.size() - 1, -1, -1):
		var bit := _bits[i]
		bit.age += delta
		if bit.age >= bit.life:
			_bits.remove_at(i)
	for bit in _bits:
		if bit.age < 0.0:
			continue
		bit.velocity.y -= bit.gravity * delta
		bit.velocity *= exp(-bit.drag * delta)
		bit.at += bit.velocity * delta
		bit.angle += bit.spin * delta
		if shown >= CAPACITY:
			continue
		var angle := atan2(bit.velocity.y, bit.velocity.x) + bit.tilt if bit.along else bit.angle
		var color := bit.color
		if bit.fades:
			color.a *= clampf((bit.life - bit.age) / maxf(bit.life * bit.fall, 0.001), 0.0, 1.0)
		var size := bit.size * bit.scale()
		if bit.flutter != 0.0:
			size.x *= cos(bit.age * bit.flutter)
		_put(_buffer, _buffer.size(), bit.place, bit.at, size, angle, color)
		shown += 1
	multimesh.visible_instance_count = shown
	if shown == 0:
		return
	_buffer.resize(CAPACITY * _STRIDE)
	multimesh.buffer = _buffer


static func _put(into: PackedFloat32Array, at: int, place: Rect2, position: Vector3, size: Vector2, angle: float, color: Color) -> void:
	into.resize(at + _STRIDE)
	var c := cos(angle)
	var s := sin(angle)
	into[at] = c * size.x
	into[at + 1] = -s * size.y
	into[at + 2] = 0.0
	into[at + 3] = position.x
	into[at + 4] = s * size.x
	into[at + 5] = c * size.y
	into[at + 6] = 0.0
	into[at + 7] = position.y
	into[at + 8] = 0.0
	into[at + 9] = 0.0
	into[at + 10] = 1.0
	into[at + 11] = position.z
	into[at + 12] = color.r
	into[at + 13] = color.g
	into[at + 14] = color.b
	into[at + 15] = color.a
	into[at + 16] = place.position.x / _ATLAS_SIZE
	into[at + 17] = place.position.y / _ATLAS_SIZE
	into[at + 18] = place.size.x / _ATLAS_SIZE
	into[at + 19] = place.size.y / _ATLAS_SIZE
