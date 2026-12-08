class_name Humanoid
extends CharVisual
## Low-poly soldier assembled from boxes, animated with simple procedural motion.
## No external assets required - this is the guaranteed fallback.

var palette: Dictionary = {}
var _mats: Dictionary = {}

var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _sh_l: Node3D
var _sh_r: Node3D
var _el_l: Node3D
var _el_r: Node3D
var _hip_l: Node3D
var _hip_r: Node3D
var _knee_l: Node3D
var _knee_r: Node3D
var _gun: Node3D
var _muzzle: Node3D

var _phase: float = 0.0
var _speed: float = 0.0
var _aim: float = 0.0
var _dead: bool = false
var _bulk: float = 1.0
var _show_weapon: bool = true
var _flash_t: float = 0.0


func setup(p: Dictionary) -> void:
	palette = p
	_bulk = float(p.get("bulk", 1.0))
	_show_weapon = bool(p.get("show_weapon", true))
	_clear()
	_assemble()
	var s: float = float(p.get("scale", 1.0))
	scale = Vector3(s, s, s)


func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()


func _mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var key := color.to_html() + str(roughness) + str(metallic)
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	_mats[key] = m
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color,
		rot: Vector3 = Vector3.ZERO, rough: float = 0.9) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color, rough)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, color: Color,
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 8
	mi.mesh = cm
	mi.material_override = _mat(color, 0.6, 0.3)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _assemble() -> void:
	var skin: Color = palette.get("skin", Color(0.72, 0.53, 0.38))
	var hair: Color = palette.get("hair", Color(0.06, 0.05, 0.05))
	var shirt: Color = palette.get("shirt", Color(0.24, 0.28, 0.18))
	var pants: Color = palette.get("pants", Color(0.34, 0.3, 0.22))
	var vest: Color = palette.get("vest", Color(0.12, 0.13, 0.12))
	var boots: Color = palette.get("boots", Color(0.08, 0.07, 0.06))
	var accent: Color = palette.get("accent", Color(0.75, 0.2, 0.15))
	var masked: bool = bool(palette.get("mask", false))
	var helmet: bool = bool(palette.get("helmet", true))
	var long_hair: bool = bool(palette.get("long_hair", false))
	var suit: bool = bool(palette.get("suit", false))

	# --- hips ---
	_hips = Node3D.new()
	_hips.position = Vector3(0, 0.95, 0)
	add_child(_hips)
	_box(_hips, Vector3(0.34 * _bulk, 0.18, 0.24 * _bulk), Vector3(0, 0.02, 0), pants)

	# --- torso ---
	_torso = Node3D.new()
	_torso.position = Vector3(0, 0.3, 0)
	_hips.add_child(_torso)
	_box(_torso, Vector3(0.44 * _bulk, 0.5, 0.27 * _bulk), Vector3.ZERO, shirt)
	if suit:
		_box(_torso, Vector3(0.46 * _bulk, 0.52, 0.29 * _bulk), Vector3(0, 0.0, 0), shirt, Vector3.ZERO, 0.7)
		# shirt front + tie
		_box(_torso, Vector3(0.16, 0.4, 0.02), Vector3(0, 0.02, -0.15), Color(0.85, 0.85, 0.82))
		_box(_torso, Vector3(0.05, 0.3, 0.02), Vector3(0, 0.02, -0.16), Color(0.5, 0.06, 0.06))
	else:
		_box(_torso, Vector3(0.5 * _bulk, 0.36, 0.33 * _bulk), Vector3(0, 0.03, 0), vest, Vector3.ZERO, 0.75)
		_box(_torso, Vector3(0.12, 0.12, 0.06), Vector3(-0.14, -0.04, -0.17), vest)
		_box(_torso, Vector3(0.12, 0.12, 0.06), Vector3(0.14, -0.04, -0.17), vest)
		_box(_torso, Vector3(0.28, 0.3, 0.16), Vector3(0, 0.02, 0.2), vest, Vector3.ZERO, 0.8)

	# --- neck / head ---
	var neck := Node3D.new()
	neck.position = Vector3(0, 0.28, 0)
	_torso.add_child(neck)
	var head_box := Node3D.new()
	head_box.position = Vector3(0, 0.13, 0)
	neck.add_child(head_box)
	_head = head_box
	_box(_head, Vector3(0.22, 0.24, 0.23), Vector3.ZERO, skin)
	if masked:
		_box(_head, Vector3(0.225, 0.11, 0.235), Vector3(0, -0.055, 0), Color(0.1, 0.1, 0.1))
	else:
		_box(_head, Vector3(0.05, 0.05, 0.02), Vector3(-0.055, 0.03, -0.12), Color(0.05, 0.04, 0.03))
		_box(_head, Vector3(0.05, 0.05, 0.02), Vector3(0.055, 0.03, -0.12), Color(0.05, 0.04, 0.03))
	if long_hair:
		_box(_head, Vector3(0.26, 0.3, 0.1), Vector3(0, -0.04, 0.11), hair)
		_box(_head, Vector3(0.25, 0.1, 0.25), Vector3(0, 0.12, 0.01), hair)
		_box(_head, Vector3(0.24, 0.26, 0.05), Vector3(0, 0.02, 0.13), hair)
	else:
		_box(_head, Vector3(0.235, 0.08, 0.245), Vector3(0, 0.11, 0), hair)
	if helmet:
		_box(_head, Vector3(0.27, 0.13, 0.28), Vector3(0, 0.11, 0), Color(0.14, 0.15, 0.12), Vector3.ZERO, 0.6)
		_box(_head, Vector3(0.29, 0.03, 0.3), Vector3(0, 0.05, 0), Color(0.1, 0.11, 0.09))
	if bool(palette.get("bandana", false)):
		_box(_head, Vector3(0.24, 0.06, 0.25), Vector3(0, 0.075, 0), accent)
		_box(_head, Vector3(0.06, 0.16, 0.02), Vector3(0.1, -0.02, 0.13), accent)

	# --- arms ---
	_sh_l = Node3D.new()
	_sh_l.position = Vector3(-0.28 * _bulk, 0.2, 0)
	_torso.add_child(_sh_l)
	_box(_sh_l, Vector3(0.13 * _bulk, 0.16, 0.17), Vector3.ZERO, shirt)
	_box(_sh_l, Vector3(0.13, 0.34, 0.15), Vector3(0, -0.18, 0), shirt)
	_el_l = Node3D.new()
	_el_l.position = Vector3(0, -0.35, 0)
	_sh_l.add_child(_el_l)
	_box(_el_l, Vector3(0.115, 0.3, 0.13), Vector3(0, -0.15, 0), skin if not suit else shirt)
	_box(_el_l, Vector3(0.12, 0.09, 0.14), Vector3(0, -0.3, 0), vest)

	_sh_r = Node3D.new()
	_sh_r.position = Vector3(0.28 * _bulk, 0.2, 0)
	_torso.add_child(_sh_r)
	_box(_sh_r, Vector3(0.13 * _bulk, 0.16, 0.17), Vector3.ZERO, shirt)
	_box(_sh_r, Vector3(0.13, 0.34, 0.15), Vector3(0, -0.18, 0), shirt)
	_el_r = Node3D.new()
	_el_r.position = Vector3(0, -0.35, 0)
	_sh_r.add_child(_el_r)
	_box(_el_r, Vector3(0.115, 0.3, 0.13), Vector3(0, -0.15, 0), skin if not suit else shirt)
	_box(_el_r, Vector3(0.12, 0.09, 0.14), Vector3(0, -0.3, 0), vest)
	var hand := Node3D.new()
	hand.position = Vector3(0, -0.32, 0)
	_el_r.add_child(hand)
	if _show_weapon:
		_build_gun(hand)

	# --- legs ---
	_hip_l = Node3D.new()
	_hip_l.position = Vector3(-0.13, 0, 0)
	_hips.add_child(_hip_l)
	_box(_hip_l, Vector3(0.16, 0.44, 0.18), Vector3(0, -0.22, 0), pants)
	_knee_l = Node3D.new()
	_knee_l.position = Vector3(0, -0.44, 0)
	_hip_l.add_child(_knee_l)
	_box(_knee_l, Vector3(0.145, 0.44, 0.16), Vector3(0, -0.22, 0), pants)
	_box(_knee_l, Vector3(0.17, 0.12, 0.27), Vector3(0, -0.45, 0.04), boots)

	_hip_r = Node3D.new()
	_hip_r.position = Vector3(0.13, 0, 0)
	_hips.add_child(_hip_r)
	_box(_hip_r, Vector3(0.16, 0.44, 0.18), Vector3(0, -0.22, 0), pants)
	_knee_r = Node3D.new()
	_knee_r.position = Vector3(0, -0.44, 0)
	_hip_r.add_child(_knee_r)
	_box(_knee_r, Vector3(0.145, 0.44, 0.16), Vector3(0, -0.22, 0), pants)
	_box(_knee_r, Vector3(0.17, 0.12, 0.27), Vector3(0, -0.45, 0.04), boots)



func _build_gun(hand: Node3D) -> void:
	_gun = Node3D.new()
	hand.add_child(_gun)
	var metal := Color(0.09, 0.09, 0.1)
	var wood := Color(0.22, 0.16, 0.1)
	_box(_gun, Vector3(0.07, 0.34, 0.12), Vector3(0, 0.0, 0), metal, Vector3.ZERO, 0.5)
	_box(_gun, Vector3(0.05, 0.2, 0.07), Vector3(0, 0.02, 0.11), metal, Vector3(0.2, 0, 0), 0.6)
	_box(_gun, Vector3(0.06, 0.16, 0.07), Vector3(0, -0.12, 0.09), wood, Vector3(0.25, 0, 0))
	_box(_gun, Vector3(0.05, 0.14, 0.05), Vector3(0, 0.24, 0.02), metal, Vector3.ZERO, 0.6)
	_cyl(_gun, 0.018, 0.3, Vector3(0, -0.3, 0), metal)
	_box(_gun, Vector3(0.02, 0.1, 0.02), Vector3(0, -0.28, -0.06), metal)
	_muzzle = Marker3D.new()
	_muzzle.position = Vector3(0, -0.46, 0)
	_gun.add_child(_muzzle)


func muzzle() -> Node3D:
	return _muzzle


func set_weapon(_kind: String) -> void:
	pass


func flash_hit() -> void:
	_flash_t = 0.14


func animate(delta: float, speed: float, aiming: bool) -> void:
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
		var e := (_flash_t / 0.14) * 1.1
		for m in _mats.values():
			if m is StandardMaterial3D:
				(m as StandardMaterial3D).emission_enabled = e > 0.01
				(m as StandardMaterial3D).emission = Color(1.0, 0.35, 0.25)
				(m as StandardMaterial3D).emission_energy_multiplier = e
	if _dead or _torso == null:
		return
	_speed = lerpf(_speed, clampf(speed, 0.0, 10.0), clampf(delta * 9.0, 0.0, 1.0))
	_aim = lerpf(_aim, 1.0 if aiming else 0.0, clampf(delta * 11.0, 0.0, 1.0))
	var moving := _speed > 0.25
	_phase += delta * (1.6 + _speed * 1.1) * (1.0 if moving else 0.4)
	var swing := clampf(_speed / 5.5, 0.0, 1.0)
	var s := sin(_phase)

	_hip_l.rotation.x = s * 0.72 * swing
	_hip_r.rotation.x = -s * 0.72 * swing
	_knee_l.rotation.x = -maxf(0.0, s) * 1.0 * swing
	_knee_r.rotation.x = -maxf(0.0, -s) * 1.0 * swing

	var arm_swing: float = 0.55 * swing * (1.0 - _aim)
	_sh_l.rotation.x = -s * arm_swing + _aim * 1.1
	_sh_r.rotation.x = s * arm_swing + _aim * 1.45
	_sh_l.rotation.z = -0.1 - _aim * 0.32
	_sh_r.rotation.z = 0.1
	_el_l.rotation.x = _aim * 0.5
	_el_r.rotation.x = 0.12 + _aim * 0.08

	var bob: float = absf(s) * 0.03 * swing
	_torso.position.y = 0.3 + bob + (1.0 - swing) * sin(_phase * 0.9) * 0.005
	_torso.rotation.z = s * 0.03 * swing
	_torso.rotation.x = _aim * 0.05
	_head.rotation.z = -s * 0.02 * swing


func reset_visual() -> void:
	_dead = false
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	if _torso != null:
		_torso.rotation = Vector3.ZERO


func set_dead() -> void:
	_dead = true
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "rotation:x", -1.45, 0.5)
	tw.tween_property(self, "position:y", 0.25, 0.5)
	if _sh_l:
		tw.tween_property(_sh_l, "rotation:z", -1.1, 0.5)
	if _sh_r:
		tw.tween_property(_sh_r, "rotation:z", 1.1, 0.5)
