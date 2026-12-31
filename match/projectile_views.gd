class_name ProjectileViews
extends Node3D
## Shows every fighter's projectiles: a copy of [member ProjectileData.scene] for
## each, turned the way it flies. It only follows the simulation, so a projectile
## that a rollback takes back simply disappears again.

## A model with this method gets the frames in flight, to spin or steam.
const _FLY := &"fly"
## A model with this method shows its own end (a splash) and then frees itself.
const _BURST := &"burst"

var _views: Dictionary[int, Node3D] = {}
var _debug: Dictionary[int, MeshInstance3D] = {}


## Updates the picture to the simulation. Called once per drawn step.
func sync(fighters: Array[Fighter]) -> void:
	var flying: Dictionary[int, bool] = {}
	for fighter in fighters:
		for shot in fighter.projectiles:
			flying[shot.id] = true
			_show(shot)
	for id: int in _views.keys():
		if flying.has(id):
			continue
		var view := _views[id]
		_views.erase(id)
		if view.has_method(_BURST):
			view.call(_BURST)
		else:
			view.queue_free()
	for id: int in _debug.keys():
		if not flying.has(id):
			_debug[id].queue_free()
			_debug.erase(id)


## Removes everything at once (a new match).
func clear() -> void:
	_views.clear()
	_debug.clear()
	for child in get_children():
		child.queue_free()


func _show(shot: Projectile) -> void:
	var at := Vector3(shot.position.x, shot.position.y, 0.0) / Units.PER_METER
	var view: Node3D = _views.get(shot.id)
	var fresh := view == null
	if fresh and shot.data.scene:
		view = shot.data.scene.instantiate() as Node3D
		_views[shot.id] = view
		add_child(view)
	if view:
		view.position = at
		# A boomerang keeps spinning the same way when it turns around.
		if fresh or shot.data.returns_after == 0:
			view.rotation.y = 0.0 if shot.direction() > 0 else PI
		if view.has_method(_FLY):
			view.call(_FLY, shot.age)
		if fresh:
			view.reset_physics_interpolation()
	_show_debug(shot, at)


func _show_debug(shot: Projectile, at: Vector3) -> void:
	if not DebugSettings.show_hitboxes:
		if _debug.has(shot.id):
			_debug[shot.id].queue_free()
			_debug.erase(shot.id)
		return
	if not _debug.has(shot.id):
		var sphere := MeshInstance3D.new()
		sphere.mesh = SphereMesh.new()
		sphere.material_override = FighterDebugDraw.shape_material(Color(1.0, 0.1, 0.1, 0.5))
		sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sphere.scale = Vector3.ONE * Units.to_meters(shot.data.hit.radius) * 2.0
		add_child(sphere)
		_debug[shot.id] = sphere
	_debug[shot.id].position = at
