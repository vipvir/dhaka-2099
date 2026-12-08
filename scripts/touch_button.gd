class_name TouchButton
extends Control
## Round on-screen button used by the mobile layout.

signal pressed_down
signal released

var text: String = "":
	set(v):
		text = v
		queue_redraw()

var radius: float = 42.0
var font_size: int = 15
var accent: Color = UI.ACCENT
var is_down: bool = false

var _touch_index: int = -1


func _ready() -> void:
	custom_minimum_size = Vector2(radius * 2.0, radius * 2.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	var c := size * 0.5
	var base := Color(0.08, 0.09, 0.11, 0.62)
	if is_down:
		base = Color(accent.r, accent.g, accent.b, 0.7)
	draw_circle(c, radius, base)
	draw_arc(c, radius - 2.0, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.85), 2.0, true)
	if text.is_empty():
		return
	var f := UI.font()
	var ts := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(f, c - Vector2(ts.x * 0.5, -ts.y * 0.26), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UI.TEXT)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch_index = event.index
		if event.pressed:
			_down()
		else:
			_up()
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down()
		else:
			_up()
		accept_event()


func _input(event: InputEvent) -> void:
	# Releases can happen outside the control, so watch the raw touch stream.
	if event is InputEventScreenTouch and not event.pressed and event.index == _touch_index:
		_touch_index = -1
		_up()


func _down() -> void:
	if is_down:
		return
	is_down = true
	pressed_down.emit()
	queue_redraw()


func _up() -> void:
	if not is_down:
		return
	is_down = false
	released.emit()
	queue_redraw()
