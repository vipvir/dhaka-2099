class_name LookPad
extends Control
## Transparent touch area on the right half of the screen: drag to look.

var target: Player = null
var _active: bool = false
var _touch_index: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not _active:
			_active = true
			_touch_index = st.index
		elif not st.pressed and st.index == _touch_index:
			_active = false
			_touch_index = -1
		accept_event()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _active and sd.index == _touch_index and target != null:
			target.look_delta(sd.relative)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_active = event.pressed
	elif event is InputEventMouseMotion and _active:
		if target != null:
			target.look_delta(event.relative)


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if not st.pressed and st.index == _touch_index:
			_active = false
			_touch_index = -1
