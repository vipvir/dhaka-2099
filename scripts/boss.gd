class_name Boss
extends Terrorist
## Don Azgar: three phases, grenades and reinforcements.

signal taunt(key: String)
signal summon_requested(count: int)
signal boss_died

var summon_1: bool = false
var summon_2: bool = false
var _grenade_left: float = 7.0


func _ready() -> void:
	max_health = 780.0
	health = 780.0
	damage = 11.0
	fire_delay = 0.62
	view_range = 65.0
	preferred_range = 12.0
	accuracy = 0.035
	move_speed = 3.2
	is_boss = true
	super()
	name = "DonAzgar"

	var label := Label3D.new()
	label.text = Globals.t("boss_name")
	label.font = UI.font()
	label.font_size = 72
	label.pixel_size = 0.0055
	label.position = Vector3(0, 2.35, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(1.0, 0.55, 0.35)
	add_child(label)


func _make_visual() -> CharVisual:
	return CharacterFactory.create("don")


func _physics_process(delta: float) -> void:
	super(delta)
	if dead or player == null:
		return
	var frac := health / max_health
	if frac < 0.66 and not summon_1:
		summon_1 = true
		taunt.emit("don_taunt2")
		summon_requested.emit(2)
		fire_delay = 0.5
	if frac < 0.32 and not summon_2:
		summon_2 = true
		taunt.emit("don_taunt3")
		summon_requested.emit(2)
		move_speed = 4.0
		damage = 14.0

	_grenade_left -= delta
	var dist := global_position.distance_to(player.global_position)
	if _grenade_left <= 0.0 and dist > 9.0 and state == "combat" and _can_see_player(dist):
		_grenade_left = 8.0 if frac > 0.5 else 5.0
		_throw_grenade()


func _throw_grenade() -> void:
	if fx_root == null or player == null:
		return
	var b := RigidBody3D.new()
	b.mass = 1.4
	b.collision_layer = 0
	b.collision_mask = Globals.LAYER_WORLD
	b.gravity_scale = 1.1
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.2, 0.14)
	m.metallic = 0.4
	m.roughness = 0.5
	mi.material_override = m
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.16
	cs.shape = shape
	b.add_child(cs)

	var start := global_position + Vector3(0, 1.7, 0)
	b.position = start
	fx_root.add_child(b)
	var to := player.global_position + Vector3(0, 0.5, 0)
	var aim := (to - start).normalized()
	b.apply_central_impulse(aim * 9.0 + Vector3.UP * 4.5 + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)))

	var timer := Timer.new()
	timer.wait_time = 2.3
	timer.one_shot = true
	b.add_child(timer)
	timer.timeout.connect(_explode_at.bind(b))
	timer.start()

	# Glowing red ground danger indicator near target
	var warn := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 5.6
	tm.outer_radius = 6.2
	tm.rings = 28
	warn.mesh = tm
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.albedo_color = Color(1.0, 0.2, 0.15, 0.7)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	warn.material_override = wm
	warn.rotation_degrees.x = 90.0
	warn.position = Vector3(to.x, 0.08, to.z)
	fx_root.add_child(warn)
	var wtw := warn.create_tween()
	wtw.tween_property(wm, "albedo_color:a", 0.15, 2.3)
	wtw.tween_callback(warn.queue_free)


func _explode_at(ball: Node3D) -> void:
	var pos: Vector3 = Vector3.ZERO
	if is_instance_valid(ball):
		pos = (ball as Node3D).global_position
		ball.queue_free()
	if fx_root == null:
		return
	if player != null:
		var d := player.global_position.distance_to(pos)
		if d < 6.5:
			var space := get_world_3d().direct_space_state
			var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 0.4, 0), player.global_position + Vector3(0, 1.0, 0), Globals.LAYER_WORLD)
			var wall_hit := space.intersect_ray(q)
			if wall_hit.is_empty():
				var dmg := 42.0 * (1.0 - d / 6.5)
				player.take_damage(maxf(10.0, dmg), pos)

	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 90.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 12.0
	p.gravity = Vector3(0, -7, 0)
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.5
	p.color = Color(1.0, 0.55, 0.15)
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	p.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.6, 0.2)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	p.material_override = m
	p.position = pos
	fx_root.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)

	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.2)
	l.light_energy = 8.0
	l.omni_range = 16.0
	l.position = pos
	fx_root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

	if Audio:
		Audio.play_3d(fx_root, "explosion", pos, 0.0)


func _die(headshot: bool = false) -> void:
	if dead:
		return
	taunt.emit("don_dead")
	boss_died.emit()
	super(headshot)
