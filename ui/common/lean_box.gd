class_name LeanBox
extends Control
## Draws its content leaning like the letters of the logo, clicks and all. The
## content fills it, and touches both sides.

## How much larger than usual the content is.
var zoom := 1.0:
	set(value):
		zoom = value
		_fit()

## Reduce the slant for tall, narrow columns to keep the controls lined up.
var lean := Look.LEAN:
	set(value):
		lean = value
		_fit()

var _content: Control
var _leaning := Node2D.new()


func _init(content: Control) -> void:
	_content = content
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_leaning)
	_leaning.add_child(_content)
	resized.connect(_fit)
	_content.minimum_size_changed.connect(_fit)


## The size its content needs.
func needed() -> Vector2:
	var least := _content.get_combined_minimum_size() * zoom
	return Vector2(least.x + lean * least.y, least.y)


func _fit() -> void:
	_leaning.transform = Transform2D(Vector2(zoom, 0.0), Vector2(-lean, 1.0) * zoom, Vector2(lean * size.y, 0.0))
	_content.size = Vector2(size.x - lean * size.y, size.y) / zoom
