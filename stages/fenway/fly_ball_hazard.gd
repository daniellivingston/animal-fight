class_name FlyBallHazard
extends TimedHazard
## The big green wall in left field is a monster, and it's sleeping off the last
## game. It opens its eyes, the three lamps on its scoreboard count down, and it
## spits a giant baseball that bounces across the infield. Run under it, shield
## it, or swing: any attack bats the ball back as a line drive, which hits harder
## and can be batted again. The snacks on balloons drift to and fro all the time.

## Radius of the ball, in units.
const RADIUS := 11.0
## Units and frames from one bounce to the next, and how high it goes in between.
const HOP := 42.0
const HOP_FRAMES := 34
const PEAK := 36.0
## Where it lands first, in units from the middle, against the way it bounces.
const FIRST := -63.0
## The last bounce is just inside the far ledge. From there it falls off the stage.
const LAST_BOUNCE := 3
const PITCH := HOP_FRAMES * LAST_BOUNCE + 58
## Swings reach this much farther for the ball than for a fighter, in units.
const SWEET_SPOT := 7.0
## A batted ball hangs on the bat for a moment, then it's gone.
const HANG := 8
const LINER := 64
const LINER_SPEED := 4.6
## It dives this fast (units/frame) until it skims the grass, so high hits reach somebody too.
const LINER_DIVE := 1.8
## Frames the ball is in the air between the monster's mouth and its first bounce.
const FLIGHT := 44
## Room to react in front of the ball, in frames.
const LOOK_AHEAD := 12
## How far the snacks drift to either side, and frames from one side to the other.
const DRIFT := 9.0
const DRIFT_FRAMES := 360
const LAMP_FRAMES := 35

@export var frank: StagePiece
@export var roll: StagePiece
@export var eye_left: MeshInstance3D
@export var eye_right: MeshInstance3D
@export var jaw_upper: Node3D
@export var jaw_lower: Node3D
@export var lamps: Array[MeshInstance3D] = []
@export var ball: MeshInstance3D
@export var shadow: MeshInstance3D
@export var dust: Spray
@export var fireworks: Array[Spray] = []
@export var crowd: MeshInstance3D

## Slot of whoever batted the ball last (0: nobody yet), on which frame of the
## strike, where the ball was, in units, and which way it went.
var batter := 0
var bat_frame := 0
var bat_x := 0
var bat_y := 0
var bat_way := 0

var _bounce := HitboxData.new()
var _liner := HitboxData.new()
var _jaw_heights := Vector2.ZERO


func _init() -> void:
	_bounce.damage = 10.0
	_bounce.angle = 60
	_bounce.base_knockback = 52.0
	_bounce.knockback_growth = 68.0
	_bounce.radius = RADIUS
	_liner.damage = 14.0
	_liner.angle = 42
	_liner.base_knockback = 60.0
	_liner.knockback_growth = 80.0
	_liner.radius = RADIUS


func _ready() -> void:
	_jaw_heights = Vector2(jaw_upper.position.y, jaw_lower.position.y)
	sync_visuals()


func reset() -> void:
	_forget_bat()
	super.reset()


func step(fighters: Array[Fighter], damage_multiplier: float) -> void:
	super.step(fighters, damage_multiplier)
	if strike_frame() < 0:
		_forget_bat()


func strike_length() -> int:
	return bat_frame + HANG + LINER if batter > 0 else PITCH


## Which way it bounces this time.
func direction() -> int:
	return 1 if visit % 2 == 0 else -1


## The middle of the ball on frame [param at] of the strike, in units.
func ball_at(at: int) -> Vector2:
	if batter > 0:
		var t := float(maxi(at - bat_frame - HANG, 0))
		return Vector2(bat_x + bat_way * LINER_SPEED * t, maxf(bat_y - LINER_DIVE * t, minf(bat_y, RADIUS)))
	var hop := clampi(at / HOP_FRAMES, 0, LAST_BOUNCE)
	var through := float(at) / HOP_FRAMES - hop
	return Vector2((FIRST + HOP * (hop + through)) * direction(), RADIUS + 4.0 * PEAK * through * (1.0 - through))


func strike(at: int, fighters: Array[Fighter], damage_multiplier: float) -> void:
	var from := ball_at(maxi(at - 1, 0))
	var to := ball_at(at)
	for fighter in fighters:
		if fighter.player_slot != batter and HitResolver.attack_touches(fighter, from, to, RADIUS + SWEET_SPOT):
			_bat(fighter, at, to)
			return
	hit_all(_liner if batter > 0 else _bounce, from, to, bat_way if batter > 0 else direction(),
			"Line drive" if batter > 0 else "Fly ball", fighters, damage_multiplier)


## Now it's everybody else's problem.
func _bat(fighter: Fighter, at: int, where: Vector2) -> void:
	batter = fighter.player_slot
	bat_frame = at
	bat_x = roundi(where.x)
	bat_y = roundi(where.y)
	bat_way = fighter.facing
	struck = 1 << batter
	fighter.enter_hitlag(HANG)


func _forget_bat() -> void:
	batter = 0
	bat_frame = 0
	bat_x = 0
	bat_y = 0
	bat_way = 0


func pose(riders: Array[Fighter]) -> void:
	var offset := 0.0
	if enabled:
		# Starts in the middle.
		var way := pingpong(float(clock) / DRIFT_FRAMES + 0.5, 1.0)
		offset = lerpf(-DRIFT, DRIFT, smoothstep(0.0, 1.0, way))
	frank.place(Vector2(offset, 0.0), false, riders)
	roll.place(Vector2(-offset, 0.0), false, riders)


func save_state() -> Array:
	return super.save_state() + [batter, bat_frame, bat_x, bat_y, bat_way]


func load_state(state: Array) -> void:
	batter = state[4]
	bat_frame = state[5]
	bat_x = state[6]
	bat_y = state[7]
	bat_way = state[8]
	super.load_state(state)


func danger_zone() -> Rect2:
	var at := strike_frame()
	var here := ball_at(maxi(at, 0))
	var zone := Rect2(here, Vector2.ZERO)
	if at >= 0:
		zone = zone.expand(ball_at(at + LOOK_AHEAD))
	return zone.grow(RADIUS + 3.0)


#region Visuals

func sync_visuals() -> void:
	draw_debug()
	var at := strike_frame() if enabled else -WARNING - 1
	_show_ball(at)
	_show_monster(at)
	var batted := at - bat_frame if batter > 0 else -1
	for i in fireworks.size():
		fireworks[i].show_at(batted - 14 - 13 * i if batted >= 0 else -1, 26)
	var cheer := smoothstep(-WARNING, -FLIGHT, at) * 0.5
	if batted >= 0:
		cheer = 1.0
	(crowd.material_override as ShaderMaterial).set_shader_parameter(&"cheer", cheer)


func _show_ball(at: int) -> void:
	ball.visible = at >= -FLIGHT
	shadow.visible = ball.visible
	dust.show_at(-1, 1)
	if not ball.visible:
		return
	var middle := ball_at(maxi(at, 0)) / Units.PER_METER
	var place := Vector3(middle.x, middle.y, 0.0)
	var size := 1.0
	if at < 0:
		var t := 1.0 + float(at) / FLIGHT
		var mouth := (jaw_upper.global_position + jaw_lower.global_position) * 0.5
		place = mouth.lerp(place, t) + Vector3(0.0, 20.0 * t * (1.0 - t), 0.0)
		size = lerpf(0.45, 1.0, t)
	var way := bat_way if batter > 0 else direction()
	var spin := at * (0.5 if batter > 0 else 0.13)
	ball.global_transform = Transform3D(Basis(Vector3(0.25, 0.1, -way).normalized(), spin).scaled(Vector3.ONE * size), place)
	# It marks the first bounce before the ball gets there.
	var height := place.y - RADIUS / Units.PER_METER if at >= 0 else 6.0 * -float(at) / FLIGHT
	var over := absf(middle.x) < 8.4 and height > -0.1
	shadow.visible = over
	shadow.global_position = Vector3(middle.x, 0.03, 0.0)
	shadow.scale = Vector3.ONE * lerpf(1.0, 0.5, clampf(height / 6.0, 0.0, 1.0))
	if at >= 0 and batter == 0:
		var hop := mini(at / HOP_FRAMES, LAST_BOUNCE)
		dust.position.x = (FIRST + HOP * hop) * direction() / Units.PER_METER
		dust.show_at(at - hop * HOP_FRAMES, 7)


func _show_monster(at: int) -> void:
	var awake := smoothstep(-WARNING, -WARNING + 26, at)
	if enabled and visit > 0 and at < -WARNING:
		# Dozes off again.
		awake = 1.0 - smoothstep(10.0, 80.0, frame)
	var gape := smoothstep(-FLIGHT - 24, -FLIGHT - 4, at) * (1.0 - smoothstep(-FLIGHT + 12, -FLIGHT + 26, at))
	var snore := 0.10 * (1.0 - awake) * (0.5 + 0.5 * sin(clock * 0.035))
	jaw_upper.position.y = _jaw_heights.x + maxf(gape, snore) * 0.85
	jaw_lower.position.y = _jaw_heights.y - maxf(gape, snore) * 0.75
	for i in lamps.size():
		lamps[i].visible = at >= -WARNING + LAMP_FRAMES * i
	var goal := ball.global_position if ball.visible else Vector3(FIRST * direction() / Units.PER_METER, 1.0, 0.0)
	for eye: MeshInstance3D in [eye_left, eye_right]:
		var toward := goal - eye.global_position
		var look := Vector2(toward.x, toward.y) / maxf(toward.length(), 1.0)
		var material := eye.material_override as ShaderMaterial
		material.set_shader_parameter(&"open", awake * (1.0 if batter > 0 else 0.72))
		material.set_shader_parameter(&"look", look * awake)

#endregion
