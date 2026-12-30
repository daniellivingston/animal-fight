class_name TitleDrift
extends Control
## What hangs in the air of the title screen: embers rise on the tiger's side,
## feathers sink on the eagle's. Only decoration, worked out from the time.

const _EMBERS := 26
const _FEATHERS := 5

var feather: Texture2D
## 0 hides everything; it follows slowly.
var strength := 0.0

var _shown := 0.0
var _time := 20.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	_shown = move_toward(_shown, strength, delta * 0.8)
	queue_redraw()


func _draw() -> void:
	if _shown <= 0.0:
		return
	for i in _EMBERS:
		var own := _random(i, 1)
		var life := fposmod(_time * lerpf(0.06, 0.15, own) + _random(i, 2), 1.0)
		var x := size.x * (_random(i, 3) * 0.62 - 0.02) + life * 90.0 + sin(_time * (0.7 + own) + i) * 16.0
		var y := size.y * (1.04 - life * lerpf(0.5, 1.05, _random(i, 4)))
		var alpha := smoothstep(0.0, 0.12, life) * smoothstep(1.0, 0.45, life) * (0.75 + 0.25 * sin(_time * 9.0 + i * 2.0))
		var color := Color(1.0, 0.72, 0.3).lerp(Color(1.0, 0.28, 0.08), life)
		var radius := lerpf(1.1, 2.6, own)
		draw_circle(Vector2(x, y), radius * 3.0, Color(color, alpha * _shown * 0.1))
		draw_circle(Vector2(x, y), radius, Color(color, alpha * _shown), true, -1.0, true)
	for i in _FEATHERS:
		var own := _random(i, 5)
		var life := fposmod(_time * lerpf(0.035, 0.06, own) + _random(i, 6), 1.0)
		var swing := sin(_time * lerpf(1.0, 1.5, own) + i * 2.4)
		var at := Vector2(size.x * lerpf(0.5, 0.99, (i + _random(i, 7)) / _FEATHERS) + swing * 60.0, size.y * (life * 1.24 - 0.12) - absf(swing) * 14.0)
		# Now and then it shows its edge.
		var turn := 0.5 + 0.5 * absf(sin(_time * lerpf(0.5, 0.9, own) + i))
		draw_set_transform(at, swing * 0.85 + lerpf(-0.9, 0.9, _random(i, 8)), Vector2(turn, 1.0) * lerpf(0.42, 0.78, own))
		draw_texture(feather, -feather.get_size() / 2.0, Color(0.62, 0.7, 0.85, 0.8 * _shown))
	draw_set_transform(Vector2.ZERO)


func _random(i: int, salt: int) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)
