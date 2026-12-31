class_name Announcer
extends Control
## The big words of a match: the countdown, "Go wild!", sudden death, the end.
## Everything is worked out from the simulation's phase and frame, so online it
## corrects itself like the fighters do.

const _COUNT := 45
const _GO_FRAMES := 50
const _WARNING_FRAMES := 110
const _MIDDLE := 0.42
## Above the winner, who has something to celebrate.
const _ABOVE := 0.17

var simulation: FightSimulation

var _text := ""
var _color := Look.CREAM
var _age := 0
var _size := 150
## Its middle, from the top to the bottom of the screen: 0 to 1.
var _height := _MIDDLE


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## What the countdown of [param of] is at, or 0 when no number is up.
static func number(of: FightSimulation) -> int:
	if of.phase != FightSimulation.Phase.COUNTDOWN or of.sudden_death or of.countdown_left() >= _COUNT * 3:
		return 0
	return of.countdown_left() / _COUNT + 1


func _process(_delta: float) -> void:
	var before := [_text, _age]
	_read()
	if before != [_text, _age]:
		queue_redraw()


func _read() -> void:
	_text = ""
	_height = _MIDDLE
	if not simulation:
		return
	var frame := simulation.phase_frame
	match simulation.phase:
		FightSimulation.Phase.COUNTDOWN:
			var left := simulation.countdown_left()
			if simulation.sudden_death:
				_say("Sudden death", Look.ALERT, 120, frame + 60)
			elif number(simulation) > 0:
				_say(str(number(simulation)), Look.CREAM, 230, _COUNT - 1 - left % _COUNT)
		FightSimulation.Phase.FIGHT:
			if not simulation.rules.is_endless() and frame < _GO_FRAMES:
				_say("Go!" if simulation.sudden_death else "Go wild!", Look.AMBER, 170, frame)
			elif simulation.sudden_death:
				# Not everybody has the walls in view when they start to move.
				var closing := frame - SmashFormulas.SUDDEN_DEATH_CLOSES_AFTER
				if closing >= 0 and closing < _WARNING_FRAMES:
					_say("Closing in!", Look.ALERT, 90, closing)
		FightSimulation.Phase.BREAK:
			var half := FightSimulation.BREAK_FRAMES / 2
			if frame < half:
				_say("Time!" if simulation.time_left() == 0 else "Both out!", Look.CREAM, 170, frame)
			else:
				_say("Sudden death", Look.ALERT, 120, frame - half)
		FightSimulation.Phase.OVER:
			_say("Time!" if simulation.time_left() == 0 and not simulation.sudden_death else "Game!", Look.AMBER, 130, frame)
			_height = _ABOVE


func _say(text: String, color: Color, font_size: int, age: int) -> void:
	_text = text
	_color = color
	_size = font_size
	_age = mini(age, 30)


func _draw() -> void:
	if _text.is_empty():
		return
	# Lands from large to normal in a few frames.
	var scale := 1.0 + 0.9 * pow(1.0 - clampf(_age / 9.0, 0.0, 1.0), 2.0)
	var width := Look.FONT.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size).x
	var height := _height
	if size.y > size.x:
		# Leave room for the outline and keep "Game!" below the meters.
		scale = minf(scale, (size.x - 40.0) / (width + _size * 0.4))
		if height == _ABOVE:
			height = maxf(0.30, 310.0 / size.y)
	draw_set_transform(Vector2(size.x * 0.5, size.y * height), deg_to_rad(-3.0), Vector2.ONE * scale)
	var at := Vector2(-width * 0.5, _size * 0.3)
	draw_string_outline(Look.FONT, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, _size / 5, Look.INK)
	draw_string(Look.FONT, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, _size, _color)
