class_name CharVisual
extends Node3D
## Base class for the two character renderers:
## Humanoid (built from code) and ModelVisual (CC0 FBX models).

func setup(_palette: Dictionary) -> void:
	pass


func animate(_delta: float, _speed: float, _aiming: bool) -> void:
	pass


func set_weapon(_kind: String) -> void:
	pass


func set_aim_pitch(_pitch: float) -> void:
	pass


func set_reloading(_on: bool) -> void:
	pass


func trigger_recoil(_amount: float = 1.0) -> void:
	pass


func flash_hit() -> void:
	pass


func set_dead() -> void:
	pass


func reset_visual() -> void:
	rotation = Vector3.ZERO
	position = Vector3.ZERO


func muzzle() -> Node3D:
	return null
