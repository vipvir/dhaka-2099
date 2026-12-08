class_name ModelVisual
extends CharVisual
## Uses the CC0 Quaternius FBX characters with 3D weapons, contact shadows,
## PBR material tuning and tactical animations (breathing, bob, sprint, pitch, recoil, reload).

var model_path: String = ""
var target_height: float = 1.8
var yaw_offset: float = 180.0

var _pivot: Node3D
var _anim: AnimationPlayer
var _idle: String = ""
var _walk: String = ""
var _run: String = ""
var _death: String = ""
var _current: String = ""
var _muzzle: Node3D
var _dead: bool = false
var _done: bool = false
var _aiming: bool = false
var _reloading: bool = false
var _speed: float = 0.0
var _aim_pitch: float = 0.0
var _bob_t: float = 0.0
var _kick: float = 0.0
var _sprint_blend: float = 0.0
var _reload_blend: float = 0.0

var _show_weapon: bool = true
var _weapon_kind: String = "rifle"
var _outfit: String = ""
var _gun: Node3D
var _skel: Skeleton3D
var _bone_torso: int = -1
var _bone_uar: int = -1
var _bone_lar: int = -1
var _bone_hr: int = -1
var _bone_ual: int = -1
var _bone_lal: int = -1
var _upper_len: float = 0.008
var _lower_len: float = 0.008

var _mats: Array[StandardMaterial3D] = []
var _flash_t: float = 0.0


static func try_create(path: String, height: float = 1.8, yaw: float = 180.0) -> ModelVisual:
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = load(path)
	if not (res is PackedScene):
		return null
	var inst: Node = (res as PackedScene).instantiate()
	if inst == null:
		return null
	var ap: AnimationPlayer = null
	for n in inst.find_children("*", "AnimationPlayer", true, false):
		if n is AnimationPlayer and (n as AnimationPlayer).get_animation_list().size() > 0:
			ap = n as AnimationPlayer
			break
	var has_idle := false
	var has_move := false
	if ap != null:
		for a in ap.get_animation_list():
			var l := str(a).to_lower()
			if l.contains("idle"):
				has_idle = true
			if l.contains("run") or l.contains("walk"):
				has_move = true
	if not has_idle or not has_move:
		inst.queue_free()
		return null

	var v := ModelVisual.new()
	v.model_path = path
	v.target_height = height
	v.yaw_offset = yaw
	v._pivot = Node3D.new()
	v.add_child(v._pivot)
	v._pivot.add_child(inst)
	return v


func setup(palette: Dictionary) -> void:
	_show_weapon = bool(palette.get("show_weapon", true))
	_weapon_kind = str(palette.get("weapon", "rifle"))
	_outfit = str(palette.get("outfit", ""))
	if _done and _show_weapon:
		set_weapon(_weapon_kind)


func _ready() -> void:
	if _done:
		return
	_done = true
	_normalise()
	_hook_animation()
	_cache_skeleton()
	_collect_materials()
	add_child(PBR.contact_shadow_disc(0.45))
	if _show_weapon:
		_attach_gun(_weapon_kind)


func _normalise() -> void:
	var a := _combined_aabb()
	if a.size.y <= 0.01:
		return
	if a.size.y < a.size.x * 0.7:
		_pivot.rotation_degrees.x = -90.0
		a = _combined_aabb()
	var k := target_height / maxf(a.size.y, 0.01)
	_pivot.scale = Vector3(k, k, k)
	_pivot.position.y = -a.position.y * k
	_pivot.rotation_degrees.y = yaw_offset


func _combined_aabb() -> AABB:
	var out := AABB()
	var first := true
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var local: AABB = mi.get_aabb()
		var t: Transform3D = global_transform.affine_inverse() * mi.global_transform
		var world: AABB = t * local
		if first:
			out = world
			first = false
		else:
			out = out.merge(world)
	return out


func _hook_animation() -> void:
	for n in find_children("*", "AnimationPlayer", true, false):
		var ap := n as AnimationPlayer
		if ap != null and ap.get_animation_list().size() > 0:
			_anim = ap
			break
	if _anim == null:
		return
	for a in _anim.get_animation_list():
		var l := str(a).to_lower()
		if _idle.is_empty() and l.contains("idle"):
			_idle = str(a)
		elif _run.is_empty() and l.contains("run"):
			_run = str(a)
		elif _walk.is_empty() and l.contains("walk"):
			_walk = str(a)
		elif _death.is_empty() and (l.contains("death") or l.contains("die")):
			_death = str(a)
	if _run.is_empty():
		_run = _walk
	if _walk.is_empty():
		_walk = _run
	for nm in [_idle, _walk, _run]:
		if not nm.is_empty():
			var anim := _anim.get_animation(nm)
			if anim != null:
				anim.loop_mode = Animation.LOOP_LINEAR
	if not _idle.is_empty():
		_current = _idle
		_anim.play(_idle)


func _cache_skeleton() -> void:
	for n in find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		if sk != null:
			_skel = sk
			break
	if _skel == null:
		return
	_bone_torso = _skel.find_bone("Torso")
	_bone_uar = _skel.find_bone("UpperArm.R")
	_bone_lar = _skel.find_bone("LowerArm.R")
	_bone_hr = _skel.find_bone("MiddleHand.R")
	if _bone_hr < 0:
		for i in _skel.get_bone_count():
			var bn := _skel.get_bone_name(i).to_lower()
			if bn.contains("hand") and (bn.contains("right") or bn.ends_with("_r") or bn.ends_with(".r") or bn.contains("hand_r")):
				_bone_hr = i
				break
	_bone_ual = _skel.find_bone("UpperArm.L")
	_bone_lal = _skel.find_bone("LowerArm.L")
	if _bone_uar >= 0 and _bone_lar >= 0 and _bone_hr >= 0:
		_upper_len = (_skel.get_bone_global_pose(_bone_lar).origin - _skel.get_bone_global_pose(_bone_uar).origin).length()
		_lower_len = (_skel.get_bone_global_pose(_bone_hr).origin - _skel.get_bone_global_pose(_bone_lar).origin).length()
		if _upper_len < 0.0001:
			_upper_len = 0.007
		if _lower_len < 0.0001:
			_lower_len = 0.007


func _collect_materials() -> void:
	_mats.clear()
	for n in _pivot.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var orig := mi.mesh.surface_get_material(s)
			if orig is StandardMaterial3D:
				var dup := (orig as StandardMaterial3D).duplicate() as StandardMaterial3D
				var nm := orig.resource_name.to_lower()
				if nm.contains("eye"):
					dup.roughness = 0.14
				elif nm.contains("skin"):
					dup.roughness = 0.68
				elif nm.contains("suit") or nm.contains("shoe") or nm.contains("boot"):
					dup.roughness = 0.55
				else:
					dup.roughness = 0.88
				if _outfit == "rakib_street":
					if nm.contains("shirt"):
						dup.albedo_color = Color(0.06, 0.06, 0.08)
						dup.roughness = 0.72
					elif nm.contains("pant"):
						dup.albedo_color = Color(0.10, 0.10, 0.12)
						dup.roughness = 0.82
					elif nm.contains("shoe") or nm.contains("boot"):
						dup.albedo_color = Color(0.82, 0.14, 0.14)
					elif nm.contains("hair"):
						dup.albedo_color = Color(0.05, 0.05, 0.06)
				mi.set_surface_override_material(s, dup)
				_mats.append(dup)
	if _outfit == "rakib_street" and _skel != null and _bone_torso >= 0:
		_attach_jacket_crest()


func _attach_jacket_crest() -> void:
	# Red street-hoodie back crest & collar attached to Torso bone
	var ba := BoneAttachment3D.new()
	ba.bone_idx = _bone_torso
	_skel.add_child(ba)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.86, 0.12, 0.14)
	red.emission_enabled = true
	red.emission = Color(0.75, 0.08, 0.1)
	red.emission_energy_multiplier = 0.35
	var crest := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.0022, 0.0004, 0.0028)
	crest.mesh = bm
	crest.material_override = red
	crest.position = Vector3(0.0, 0.0017, 0.0018)
	ba.add_child(crest)


func set_weapon(kind: String) -> void:
	_weapon_kind = kind
	if not _show_weapon or not _done:
		return
	if _gun != null and is_instance_valid(_gun):
		_gun.queue_free()
		_gun = null
		_muzzle = null
	_attach_gun(kind)


func set_aim_pitch(pitch: float) -> void:
	_aim_pitch = clampf(pitch, -0.85, 0.55)


func set_reloading(on: bool) -> void:
	_reloading = on


func trigger_recoil(amount: float = 1.0) -> void:
	_kick = minf(1.2, _kick + 0.55 * amount)


func _attach_gun(kind: String) -> void:
	var gun := Weapons.create_model(kind)
	if _skel != null and _bone_hr >= 0:
		add_child(gun)
	else:
		var k := maxf(_pivot.scale.x, 0.001)
		gun.scale = Vector3.ONE / k
		gun.position = Vector3(0.24, target_height * 0.72, -0.18) / k
		_pivot.add_child(gun)
	_gun = gun
	_muzzle = gun.get_node_or_null("Muzzle") as Node3D
	_update_pose_and_gun()


func _process(delta: float) -> void:
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
		var e := (_flash_t / 0.14) * 1.2
		for m in _mats:
			m.emission_enabled = e > 0.01
			m.emission = Color(1.0, 0.35, 0.25)
			m.emission_energy_multiplier = e

	_kick = lerpf(_kick, 0.0, clampf(delta * 14.0, 0.0, 1.0))
	var want_sprint := 1.0 if (_speed > 5.4 and not _aiming and not _reloading) else 0.0
	_sprint_blend = lerpf(_sprint_blend, want_sprint, clampf(delta * 8.0, 0.0, 1.0))
	_reload_blend = lerpf(_reload_blend, 1.0 if _reloading else 0.0, clampf(delta * 10.0, 0.0, 1.0))
	_bob_t += delta * (2.1 if _speed < 0.3 else (5.5 + _speed * 1.15))

	_update_pose_and_gun()


func _update_pose_and_gun() -> void:
	if _dead or not _show_weapon or _skel == null or not is_instance_valid(_skel) or not _skel.is_inside_tree():
		return
	var gun_dir := -global_transform.basis.z.normalized()
	if _bone_uar >= 0 and _bone_lar >= 0 and _bone_hr >= 0:
		gun_dir = _pose_arms_world()
	if _gun != null and is_instance_valid(_gun) and _bone_hr >= 0:
		var xf := _skel.global_transform * _skel.get_bone_global_pose(_bone_hr)
		var up := Vector3.UP
		var right := gun_dir.cross(up).normalized()
		if right.length() < 0.01:
			right = global_transform.basis.x.normalized()
		up = right.cross(gun_dir).normalized()
		var aim_basis := Basis(right, up, -gun_dir)
		# Kickback along -gun_dir when firing
		var kick_offset := -gun_dir * (_kick * 0.065)
		_gun.global_transform = Transform3D(aim_basis, xf.origin - gun_dir * 0.01 - up * 0.02 + kick_offset)


func _pose_arms_world() -> Vector3:
	var inv_b := _skel.global_transform.basis.inverse()
	var fwd := -global_transform.basis.z.normalized()
	var right := global_transform.basis.x.normalized()
	var up := Vector3.UP
	var sk_up := (inv_b * up).normalized()

	# Subtle breathing + walk bob + recoil lift + sprint/reload angles
	var move_amt := clampf(_speed / 5.0, 0.0, 1.0)
	var breath := sin(_bob_t) * 0.025 * (1.0 - move_amt)
	var bob_y := sin(_bob_t * 2.0) * 0.045 * move_amt
	var bob_x := cos(_bob_t) * 0.04 * move_amt

	# Aim direction follows vertical pitch when aiming/ready; angled across chest when sprinting/reloading
	var pitch_y := clampf(_aim_pitch * 0.85, -0.65, 0.55) + _kick * 0.14
	var aim_fwd := (fwd + up * (pitch_y + breath + bob_y) + right * bob_x).normalized()
	var sprint_fwd := (fwd * 0.55 - right * 0.75 + up * (-0.28 + bob_y * 1.4)).normalized()
	var reload_fwd := (fwd * 0.65 - right * 0.45 - up * 0.35).normalized()

	var gun_dir := aim_fwd.lerp(sprint_fwd, _sprint_blend).lerp(reload_fwd, _reload_blend).normalized()

	var upper_world := (gun_dir * 0.72 + up * (-0.42 if not _aiming else -0.18) + right * (0.12 - _sprint_blend * 0.15)).normalized()
	var lower_world := (gun_dir * 0.96 + up * (0.16 + _kick * 0.12 - _reload_blend * 0.25) - right * 0.26).normalized()

	var sh_pos := _skel.get_bone_global_pose(_bone_uar).origin
	var y_u := (inv_b * upper_world).normalized()
	var x_u := y_u.cross(sk_up)
	if x_u.length() < 0.001:
		x_u = Vector3.RIGHT
	x_u = x_u.normalized()
	var z_u := x_u.cross(y_u).normalized()
	_skel.set_bone_global_pose_override(_bone_uar, Transform3D(Basis(x_u, y_u, z_u), sh_pos), 1.0, true)

	var elbow_pos := sh_pos + y_u * _upper_len
	var y_l := (inv_b * lower_world).normalized()
	var x_l := y_l.cross(sk_up)
	if x_l.length() < 0.001:
		x_l = Vector3.RIGHT
	x_l = x_l.normalized()
	var z_l := x_l.cross(y_l).normalized()
	_skel.set_bone_global_pose_override(_bone_lar, Transform3D(Basis(x_l, y_l, z_l), elbow_pos), 1.0, true)

	var hand_pos := elbow_pos + y_l * _lower_len
	_skel.set_bone_global_pose_override(_bone_hr, Transform3D(Basis(x_l, y_l, z_l), hand_pos), 1.0, true)

	if _bone_ual >= 0 and _bone_lal >= 0:
		var sh_l := _skel.get_bone_global_pose(_bone_ual).origin
		var ual_world := (gun_dir * 0.65 + up * (-0.42 + _reload_blend * 0.15) + right * 0.22).normalized()
		var y_ul := (inv_b * ual_world).normalized()
		var x_ul := y_ul.cross(sk_up).normalized()
		var z_ul := x_ul.cross(y_ul).normalized()
		_skel.set_bone_global_pose_override(_bone_ual, Transform3D(Basis(x_ul, y_ul, z_ul), sh_l), 0.9, true)
		var elb_l := sh_l + y_ul * _upper_len
		var reload_dip := sin(_bob_t * 3.0) * 0.16 * _reload_blend
		var lal_world := (gun_dir * 0.78 + up * (0.25 + reload_dip) + right * (0.46 - _reload_blend * 0.18)).normalized()
		var y_ll := (inv_b * lal_world).normalized()
		var x_ll := y_ll.cross(sk_up).normalized()
		var z_ll := x_ll.cross(y_ll).normalized()
		_skel.set_bone_global_pose_override(_bone_lal, Transform3D(Basis(x_ll, y_ll, z_ll), elb_l), 0.9, true)

	return gun_dir


func muzzle() -> Node3D:
	return _muzzle


func flash_hit() -> void:
	_flash_t = 0.14


func animate(_delta: float, speed: float, aiming: bool) -> void:
	_speed = speed
	_aiming = aiming
	if _anim == null or _dead:
		return
	var want := _idle
	if speed > 3.6 and not _run.is_empty():
		want = _run
		_anim.speed_scale = clampf(speed / 5.4, 0.85, 1.35)
	elif speed > 0.25 and not _walk.is_empty():
		want = _walk
		_anim.speed_scale = clampf(speed / 3.0, 0.8, 1.25)
	else:
		_anim.speed_scale = 1.0
	if want.is_empty():
		return
	if want != _current:
		_current = want
		_anim.play(want, 0.22)


func reset_visual() -> void:
	_dead = false
	_flash_t = 0.0
	_kick = 0.0
	_reloading = false
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	if _gun != null and is_instance_valid(_gun):
		_gun.visible = _show_weapon
	if _anim != null and not _idle.is_empty():
		_current = _idle
		_anim.play(_idle)


func set_dead() -> void:
	_dead = true
	if _skel != null and is_instance_valid(_skel):
		_skel.clear_bones_global_pose_override()
	if _gun != null and is_instance_valid(_gun):
		_gun.visible = false
	if _anim != null and not _death.is_empty():
		_anim.speed_scale = 1.0
		_anim.play(_death, 0.15)
		_anim.seek(0.0, true)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "rotation:x", -1.4, 0.45)
