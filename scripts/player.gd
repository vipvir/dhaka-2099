class_name Player
extends CharacterBody3D
## Rakib: over-the-shoulder third-person movement, multi-weapon arsenal, hitscan combat.

signal health_changed(health: float, armor: float)
signal ammo_changed(mag: int, reserve: int)
signal reload_changed(reloading: bool, duration: float)
signal weapon_changed(kind: String, mag: int, reserve: int, unlocked: Array)
signal weapon_unlocked(kind: String)
signal died
signal hit_confirmed(headshot: bool)
signal hit_damage(amount: float, headshot: bool)
signal damaged(amount: float)
signal prompt_changed(text: String)
signal interact_pressed(target: Node3D)

const WALK := 5.0
const SPRINT := 7.8
const AIM_SPEED := 2.6
const ACCEL := 16.0
const JUMP := 7.4
const GRAVITY := 22.0

var max_health: float = 100.0
var health: float = 100.0
var armor: float = 50.0
var max_armor: float = 100.0

var current_weapon: String = "rifle"
var unlocked_weapons: Array = ["rifle", "smg"]
var _arsenal: Dictionary = {}

var mag_size: int = 30
var mag: int = 30
var reserve: int = 150
var damage: float = 25.0
var headshot_mult: float = 2.3
var fire_delay: float = 0.10
var reload_time: float = 1.65

var active: bool = false
var aiming: bool = false
var reloading: bool = false
var alive: bool = true
var is_touch: bool = false

var shots_fired: int = 0
var shots_hit: int = 0

var fx_root: Node3D = null

var _yaw: float = 0.0
var _pitch: float = -0.10
var _visual: CharVisual = null
var _head: Node3D
var _arm: SpringArm3D
var _camera: Camera3D
var _cooldown: float = 0.0
var _reload_left: float = 0.0
var _fire_held: bool = false
var _just_pressed_fire: bool = false
var _recoil: float = 0.0
var _shake: float = 0.0
var _no_damage_time: float = 0.0
var _prompt_check: float = 0.0
var _prompt_target: Node3D = null
var _dry_t: float = 0.0

var _touch_vector: Vector2 = Vector2.ZERO
var _jump_queued: bool = false

var _tracer_mat: StandardMaterial3D
var _flash_mat: StandardMaterial3D


func _ready() -> void:
	collision_layer = 2
	collision_mask = Globals.LAYER_WORLD | Globals.LAYER_ENEMY
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.4
	max_slides = 6
	slide_on_ceiling = false

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)

	_head = Node3D.new()
	_head.position = Vector3(0, 1.56, 0)
	add_child(_head)

	_arm = SpringArm3D.new()
	_arm.position = Vector3(0.54, 0.06, 0.0)
	_arm.spring_length = 3.25
	_arm.margin = 0.25
	_arm.collision_mask = Globals.LAYER_WORLD
	_head.add_child(_arm)

	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 72.0
	_camera.near = 0.05
	_arm.add_child(_camera)

	_visual = CharacterFactory.create("rakib")
	add_child(_visual)

	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat.albedo_color = Color(1.0, 0.85, 0.5, 0.9)
	_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.albedo_color = Color(1.0, 0.7, 0.25)
	_flash_mat.emission_enabled = true
	_flash_mat.emission = Color(1.0, 0.6, 0.2)
	_flash_mat.emission_energy_multiplier = 4.0

	_init_arsenal()


func _init_arsenal() -> void:
	_arsenal.clear()
	for w in Weapons.ORDER:
		var spec := Weapons.get_spec(w)
		_arsenal[w] = {
			"mag": int(spec["mag_size"]),
			"reserve": int(spec["start_reserve"]),
		}
	unlocked_weapons = ["rifle", "shotgun"]
	switch_weapon("rifle")


func reset_body(pos: Vector3, yaw: float = 0.0) -> void:
	global_position = pos
	_yaw = yaw
	velocity = Vector3.ZERO
	health = max_health
	armor = 50.0
	alive = true
	reloading = false
	_reload_left = 0.0
	shots_fired = 0
	shots_hit = 0
	rotation.y = yaw
	_init_arsenal()
	_visual.visible = true
	_visual.reset_visual()
	health_changed.emit(health, armor)
	ammo_changed.emit(mag, reserve)


func camera() -> Camera3D:
	return _camera


func visual() -> CharVisual:
	return _visual


func switch_weapon(kind: String) -> void:
	if not (kind in unlocked_weapons):
		return
	if reloading:
		reloading = false
		_reload_left = 0.0
		reload_changed.emit(false, 0.0)
	_save_current_ammo()
	current_weapon = kind
	var spec := Weapons.get_spec(kind)
	var st: Dictionary = _arsenal.get(kind, {"mag": int(spec["mag_size"]), "reserve": int(spec["start_reserve"])})
	mag_size = int(spec["mag_size"])
	mag = int(st["mag"])
	reserve = int(st["reserve"])
	damage = float(spec["damage"])
	headshot_mult = float(spec["headshot"])
	fire_delay = float(spec["fire_delay"])
	reload_time = float(spec["reload_time"])
	if _visual != null:
		_visual.set_weapon(kind)
	ammo_changed.emit(mag, reserve)
	weapon_changed.emit(current_weapon, mag, reserve, unlocked_weapons)


func cycle_weapon() -> void:
	if unlocked_weapons.size() <= 1:
		return
	var idx := unlocked_weapons.find(current_weapon)
	var nxt := str(unlocked_weapons[(idx + 1) % unlocked_weapons.size()])
	switch_weapon(nxt)
	if Audio:
		Audio.play_ui("click", -4.0)


func give_weapon(kind: String) -> void:
	var spec := Weapons.get_spec(kind)
	var is_new := not (kind in unlocked_weapons)
	if is_new:
		unlocked_weapons.append(kind)
		_arsenal[kind] = {
			"mag": int(spec["mag_size"]),
			"reserve": int(spec["start_reserve"]),
		}
		weapon_unlocked.emit(kind)
	else:
		var st: Dictionary = _arsenal.get(kind, {})
		st["reserve"] = mini(int(spec["max_reserve"]), int(st.get("reserve", 0)) + int(spec["mag_size"]) * 2)
		_arsenal[kind] = st
	switch_weapon(kind)


func _save_current_ammo() -> void:
	if _arsenal.has(current_weapon):
		_arsenal[current_weapon]["mag"] = mag
		_arsenal[current_weapon]["reserve"] = reserve


func look_delta(rel: Vector2) -> void:
	if not active:
		return
	var sens := 0.0028 * Globals.sensitivity
	_yaw -= rel.x * sens
	_pitch = clampf(_pitch - rel.y * sens, -1.15, 0.58)


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look_delta((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			set_aiming(mb.pressed)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_just_pressed_fire = true
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cycle_weapon()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cycle_weapon()
	elif event is InputEventKey and (event as InputEventKey).pressed:
		var kc := (event as InputEventKey).physical_keycode
		if kc == KEY_1:
			switch_weapon("rifle")
		elif kc == KEY_2:
			switch_weapon("smg")
		elif kc == KEY_3:
			switch_weapon("shotgun")
		elif kc == KEY_4:
			switch_weapon("sniper")


func set_aiming(on: bool) -> void:
	if not active:
		on = false
	aiming = on


func set_fire(on: bool) -> void:
	if on and not _fire_held:
		_just_pressed_fire = true
	_fire_held = on


func _physics_process(delta: float) -> void:
	if not active or not alive:
		return
	rotation.y = _yaw
	_head.rotation.x = _pitch

	var input := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_forward", "move_back"))
	if is_touch and _touch_vector.length() > 0.01:
		input = _touch_vector
	var dir := (transform.basis * Vector3(input.x, 0, input.y))
	if dir.length() > 1.0:
		dir = dir.normalized()

	var sprinting := (Input.is_action_pressed("sprint") or (is_touch and input.length() > 0.82)) and not aiming and input.length() > 0.2
	var speed := SPRINT if sprinting else (AIM_SPEED if aiming else WALK)
	var target := dir * speed
	var horiz := Vector3(velocity.x, 0, velocity.z)
	horiz = horiz.lerp(target, clampf(ACCEL * delta, 0.0, 1.0))
	velocity.x = horiz.x
	velocity.z = horiz.z

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if (Input.is_action_just_pressed("jump") or _jump_queued) and is_on_floor():
		velocity.y = JUMP
	_jump_queued = false

	move_and_slide()

	var flat := velocity
	flat.y = 0.0
	if _visual != null:
		_visual.set_aim_pitch(_pitch)
		_visual.animate(delta, flat.length(), aiming)

	var spec := Weapons.get_spec(current_weapon)
	var ads_fov := float(spec.get("ads_fov", 56.0))
	var target_fov := ads_fov if aiming else (77.5 if sprinting else 72.0)
	_recoil = lerpf(_recoil, 0.0, clampf(delta * 9.0, 0.0, 1.0))
	_shake = lerpf(_shake, 0.0, clampf(delta * 7.0, 0.0, 1.0))
	_arm.spring_length = lerpf(_arm.spring_length, 1.95 if aiming else (3.55 if sprinting else 3.25), clampf(delta * 9.0, 0.0, 1.0))
	_arm.position.x = lerpf(_arm.position.x, 0.42 if aiming else 0.54, clampf(delta * 9.0, 0.0, 1.0))
	_camera.fov = lerpf(_camera.fov, target_fov, clampf(delta * 8.5, 0.0, 1.0))
	var stride_bob := sin(Time.get_ticks_msec() * 0.012) * clampf(flat.length() / 7.5, 0.0, 1.0) * (0.018 if not aiming else 0.005)
	_camera.h_offset = randf_range(-1.0, 1.0) * _shake * 0.045
	_camera.v_offset = stride_bob + randf_range(-1.0, 1.0) * _shake * 0.045
	_camera.rotation.x = _recoil * 0.28

	_cooldown = maxf(0.0, _cooldown - delta)
	_dry_t = maxf(0.0, _dry_t - delta)
	_no_damage_time += delta

	if reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()
	else:
		var is_auto := bool(spec.get("auto", true))
		var wants_fire := (_fire_held or Input.is_action_pressed("fire")) if is_auto else (_just_pressed_fire or Input.is_action_just_pressed("fire"))
		if wants_fire:
			_try_fire()
	_just_pressed_fire = false

	if Input.is_action_just_pressed("reload"):
		start_reload()
	if Input.is_action_just_pressed("interact"):
		_try_interact()

	_prompt_check -= delta
	if _prompt_check <= 0.0:
		_prompt_check = 0.15
		_update_prompt()

	if _no_damage_time > 7.0 and health < max_health:
		health = minf(max_health, health + 3.0 * delta)
		health_changed.emit(health, armor)


func request_jump() -> void:
	_jump_queued = true


func set_touch_vector(v: Vector2) -> void:
	_touch_vector = v


func _try_fire() -> void:
	if _cooldown > 0.0 or reloading or not alive:
		return
	if mag <= 0:
		if reserve > 0:
			start_reload()
		elif _dry_t <= 0.0:
			_dry_t = 0.35
			if Audio:
				Audio.play_ui("dryfire", -4.0)
		return

	var spec := Weapons.get_spec(current_weapon)
	_cooldown = fire_delay
	mag -= 1
	shots_fired += 1
	_save_current_ammo()
	ammo_changed.emit(mag, reserve)

	var cam := _camera
	var cam_origin := cam.global_position
	var aim := -cam.global_transform.basis.z
	var space := get_world_3d().direct_space_state

	# First determine target point along camera view (starting ahead of player plane)
	var player_plane_dist := maxf(0.5, (global_position - cam_origin).dot(aim))
	var q_view := PhysicsRayQueryParameters3D.create(
		cam_origin + aim * player_plane_dist,
		cam_origin + aim * 320.0,
		Globals.LAYER_WORLD | Globals.LAYER_ENEMY
	)
	q_view.exclude = [get_rid()]
	var view_hit: Dictionary = space.intersect_ray(q_view)
	var aim_point: Vector3 = cam_origin + aim * 160.0 if view_hit.is_empty() else (view_hit.position as Vector3)

	var mp := muzzle_position()
	var fire_origin := global_position + Vector3(0, 1.45, 0)
	var base_dir: Vector3 = (aim_point - fire_origin).normalized()
	var right_b: Vector3 = base_dir.cross(Vector3.UP).normalized()
	if right_b.length() < 0.01:
		right_b = cam.global_transform.basis.x
	var up_b: Vector3 = right_b.cross(base_dir).normalized()

	var pellets := int(spec.get("pellets", 1))
	var moving_penalty := 0.85 if Vector2(velocity.x, velocity.z).length() > 1.5 else 0.0
	var base_deg := float(spec.get("spread_aim", 0.35) if aiming else spec.get("spread_hip", 1.05))
	var spread := deg_to_rad(base_deg + moving_penalty + _recoil * 2.6)

	var any_hit := false
	var any_head := false
	var total_dmg := 0.0

	for _p in pellets:
		var ang := randf() * TAU
		var rad := sqrt(randf()) * spread
		var dir: Vector3 = (base_dir + right_b * cos(ang) * tan(rad) + up_b * sin(ang) * tan(rad)).normalized()
		var q := PhysicsRayQueryParameters3D.create(fire_origin, fire_origin + dir * 320.0, Globals.LAYER_WORLD | Globals.LAYER_ENEMY)
		q.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		var end: Vector3 = fire_origin + dir * 120.0
		if not hit.is_empty():
			end = hit.position as Vector3
			var col: Object = hit.collider
			if col != null and is_instance_valid(col) and col.has_method("take_damage"):
				var dmg := damage
				var head := false
				var node3d := col as Node3D
				if node3d != null and hit.position.y - node3d.global_position.y > 1.46:
					dmg *= headshot_mult
					head = true
				col.call("take_damage", dmg, hit.position, head)
				any_hit = true
				if head:
					any_head = true
				total_dmg += dmg
			_spawn_impact(hit.position, hit.normal)
		_spawn_tracer(mp, end)

	if any_hit:
		shots_hit += 1
		hit_confirmed.emit(any_head)
		hit_damage.emit(total_dmg, any_head)
		if any_head and Audio:
			Audio.play_ui("headshot", -6.0)

	_muzzle_flash(mp)
	_eject_shell(mp)
	var kick := float(spec.get("recoil_kick", 0.09))
	if _visual != null:
		_visual.trigger_recoil(kick * 10.0)
	_recoil = minf(0.85, _recoil + kick * (0.45 if aiming else 1.0))
	_shake = minf(1.5, _shake + kick * 2.2)
	if fx_root != null and Audio:
		Audio.play_3d(fx_root, str(spec.get("sfx", "shot")), mp, -4.0)


func start_reload() -> void:
	if reloading or mag >= mag_size or reserve <= 0 or not alive:
		return
	reloading = true
	_reload_left = reload_time
	if _visual != null:
		_visual.set_reloading(true)
	reload_changed.emit(true, reload_time)
	if Audio:
		Audio.play_ui("reload", -2.0)


func _finish_reload() -> void:
	reloading = false
	_reload_left = 0.0
	if _visual != null:
		_visual.set_reloading(false)
	var need := mag_size - mag
	var take: int = mini(need, reserve)
	mag += take
	reserve -= take
	_save_current_ammo()
	ammo_changed.emit(mag, reserve)
	reload_changed.emit(false, 0.0)


func add_ammo(n: int) -> void:
	var spec := Weapons.get_spec(current_weapon)
	reserve = mini(reserve + n, int(spec.get("max_reserve", 400)))
	_save_current_ammo()
	ammo_changed.emit(mag, reserve)


func heal(n: float) -> void:
	health = minf(max_health, health + n)
	health_changed.emit(health, armor)


func add_armor(n: float) -> void:
	armor = minf(max_armor, armor + n)
	health_changed.emit(health, armor)


func take_damage(amount: float, _from: Vector3 = Vector3.ZERO) -> void:
	if not alive:
		return
	if armor > 0.0:
		var absorbed := minf(armor, amount * 0.65)
		armor -= absorbed
		amount -= absorbed
	health -= amount
	_no_damage_time = 0.0
	_shake = minf(2.0, _shake + 0.5)
	damaged.emit(amount)
	health_changed.emit(health, armor)
	if health <= 0.0:
		_die()


func _die() -> void:
	alive = false
	active = false
	set_fire(false)
	if _visual != null:
		_visual.set_dead()
	died.emit()


func muzzle_position() -> Vector3:
	if _visual != null:
		var m := _visual.muzzle()
		if m != null and is_instance_valid(m):
			return m.global_position
	return global_position + Vector3(0, 1.38, 0) - global_transform.basis.z * 0.7


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	if fx_root == null:
		return
	var dist := from.distance_to(to)
	if dist < 0.1:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.025, 0.025, dist)
	mi.mesh = bm
	mi.material_override = _tracer_mat
	fx_root.add_child(mi)
	mi.global_position = (from + to) * 0.5
	if from.distance_to(to) > 0.05:
		mi.look_at(to, Vector3.UP)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1.0, 1.0, 0.2), 0.08)
	tw.tween_callback(mi.queue_free)


func _muzzle_flash(at: Vector3) -> void:
	if fx_root == null:
		return
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.65, 0.25)
	l.light_energy = 3.5
	l.omni_range = 6.0
	l.position = at
	fx_root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.07)
	tw.tween_callback(l.queue_free)

	var flash := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	flash.mesh = sm
	flash.material_override = _flash_mat
	flash.position = at
	fx_root.add_child(flash)
	var tw2 := flash.create_tween()
	tw2.tween_property(flash, "scale", Vector3(0.1, 0.1, 0.1), 0.06)
	tw2.tween_callback(flash.queue_free)

	# Muzzle gunsmoke puff
	var smoke := MeshInstance3D.new()
	var ssm := SphereMesh.new()
	ssm.radius = 0.09
	ssm.height = 0.18
	smoke.mesh = ssm
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.75, 0.72, 0.68, 0.35)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.material_override = smat
	smoke.position = at
	fx_root.add_child(smoke)
	var stw := smoke.create_tween()
	stw.set_parallel(true)
	stw.tween_property(smoke, "position", at + Vector3(0, 0.35, 0), 0.38)
	stw.tween_property(smoke, "scale", Vector3.ONE * 2.4, 0.38)
	stw.tween_property(smat, "albedo_color:a", 0.0, 0.38)
	stw.chain().tween_callback(smoke.queue_free)


func _eject_shell(muzzle_pos: Vector3) -> void:
	if fx_root == null:
		return
	var shell := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.014, 0.014, 0.042)
	shell.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.88, 0.72, 0.28)
	m.metallic = 0.85
	m.roughness = 0.25
	shell.material_override = m
	var right := global_transform.basis.x
	var fwd := -global_transform.basis.z
	var start := muzzle_pos - fwd * 0.42 + right * 0.08
	shell.position = start
	fx_root.add_child(shell)
	var land := start + right * randf_range(0.55, 1.1) + Vector3(0, -1.1, 0) - fwd * randf_range(0.1, 0.4)
	var tw := shell.create_tween()
	tw.set_parallel(true)
	tw.tween_property(shell, "position:x", land.x, 0.42)
	tw.tween_property(shell, "position:z", land.z, 0.42)
	tw.tween_property(shell, "position:y", start.y + 0.32, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(shell, "rotation", Vector3(randf() * 9.0, randf() * 9.0, randf() * 9.0), 0.42)
	tw.chain().tween_property(shell, "position:y", maxf(0.03, land.y), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(shell.queue_free)


func _spawn_impact(at: Vector3, normal: Vector3) -> void:
	if fx_root == null:
		return
	var p := CPUParticles3D.new()
	p.amount = 8
	p.lifetime = 0.35
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = normal
	p.spread = 35.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -9, 0)
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.12
	p.color = Color(0.9, 0.75, 0.5)
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	p.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.8, 0.5)
	p.material_override = m
	p.position = at
	p.emitting = true
	fx_root.add_child(p)
	p.finished.connect(p.queue_free)


func interact_now() -> void:
	_try_interact()


func current_spread() -> float:
	var spec := Weapons.get_spec(current_weapon)
	var moving := Vector2(velocity.x, velocity.z).length() > 1.5
	var base := float(spec.get("spread_aim", 0.35) if aiming else spec.get("spread_hip", 1.5))
	return base + (0.85 if moving else 0.0) + _recoil * 2.2


func _try_interact() -> void:
	if _prompt_target != null and is_instance_valid(_prompt_target):
		interact_pressed.emit(_prompt_target)


func _update_prompt() -> void:
	var best: Node3D = null
	var best_d := 3.6
	var text := ""
	for n in get_tree().get_nodes_in_group("clue"):
		var c := n as Clue
		if c == null or not is_instance_valid(c) or c.taken:
			continue
		var d := global_position.distance_to(c.global_position)
		if d < best_d:
			best_d = d
			best = c
			text = Globals.t("prompt_clue")
	if text.is_empty():
		for n in get_tree().get_nodes_in_group("eva"):
			var e := n as Node3D
			if e == null or not is_instance_valid(e):
				continue
			var d := global_position.distance_to(e.global_position + Vector3(0, 1, 0))
			if d < 4.2:
				if Globals.eva_free:
					best_d = d
					best = e
					text = Globals.t("prompt_free")
				else:
					text = Globals.t("cage_locked")
	if best != _prompt_target or _last_prompt != text:
		_prompt_target = best
		_last_prompt = text
		prompt_changed.emit(text)


var _last_prompt: String = ""
