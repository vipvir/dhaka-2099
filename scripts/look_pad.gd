class_name LookPad
extends Control
## Transparent touch area on the right half of the screen: drag to look.

var target: Player = null
var _active: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_active = event.pressed
		accept_event()
	elif event is InputEventScreenDrag:
		if target != null:
			target.look_delta(event.relative)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_active = event.pressed
	elif event is InputEventMouseMotion and _active:
		if target != null:
			target.look_delta(event.relative)
