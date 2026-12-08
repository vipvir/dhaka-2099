class_name VirtualStick
extends Control
## On-screen movement stick. value is a normalised Vector2 (-1..1).

signal changed(v: Vector2)

var value: Vector2 = Vector2.ZERO
var radius: float = 86.0
var knob_radius: float = 34.0
var active: bool = false

var _touch_index: int = -1


func _ready() -> void:
	custom_minimum_size = Vector2(radius * 2.0, radius * 2.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _center() -> Vector2:
	return get_global_rect().position + size * 0.5


func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, radius, Color(0.06, 0.07, 0.08, 0.45))
	draw_arc(c, radius - 2.0, 0.0, TAU, 40, Color(1, 1, 1, 0.18), 2.0, true)
	draw_arc(c, radius * 0.55, 0.0, TAU, 32, Color(1, 1, 1, 0.1), 1.5, true)
	var kp := c + value * radius * 0.72
	draw_circle(kp, knob_radius, Color(0.95, 0.7, 0.3, 0.55 if active else 0.35))
	draw_arc(kp, knob_radius - 1.0, 0.0, TAU, 28, Color(1, 1, 1, 0.4), 1.5, true)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch_index = event.index
		if event.pressed:
			active = true
			_update_from(event.position + get_global_rect().position)
		else:
			_reset()
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			active = true
			_update_from(get_global_mouse_position())
		else:
			_reset()
		accept_event()


func _input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventScreenDrag and event.index == _touch_index:
		_update_from(event.position + get_global_rect().position)
	elif event is InputEventScreenTouch and not event.pressed and event.index == _touch_index:
		_reset()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
			and DisplayServer.is_touchscreen_available() == false:
		_update_from(get_global_mouse_position())


func _update_from(global_pos: Vector2) -> void:
	var d := global_pos - _center()
	if d.length() > radius:
		d = d.normalized() * radius
	value = d / radius
	if absf(value.x) < 0.12:
		value.x = 0.0
	if absf(value.y) < 0.12:
		value.y = 0.0
	queue_redraw()
	changed.emit(value)


func _reset() -> void:
	active = false
	value = Vector2.ZERO
	_touch_index = -1
	queue_redraw()
	changed.emit(value)
