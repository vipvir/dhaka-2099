class_name Terrorist
extends CharacterBody3D
## Standard enemy: patrol, spot, chase, shoot, die.

signal died(enemy)
signal damaged(enemy)

const GRAVITY := 22.0

var max_health: float = 100.0
var health: float = 100.0
var damage: float = 7.0
var fire_delay: float = 1.15
var view_range: float = 36.0
var preferred_range: float = 13.0
var accuracy: float = 0.055
var move_speed: float = 3.1
var is_boss: bool = false

var player: Player = null
var fx_root: Node3D = null
var patrol_points: Array = []

var state: String = "patrol"
var dead: bool = false

var _visual: CharVisual
var _point_i: int = 0
var _wait: float = 0.0
var _fire_t: float = 1.0
var _see_t: float = 0.0
var _lost_t: float = 0.0
var _last_seen: Vector3 = Vector3.ZERO
var _strafe: float = 1.0
var _strafe_t: float = 0.0
var _stuck_t: float = 0.0
var _flash_t: float = 0.0
var _phase: int = 0
var _grenade_t: float = 6.0

var _tracer_mat: StandardMaterial3D


func _ready() -> void:
	collision_layer = Globals.LAYER_ENEMY
	collision_mask = Globals.LAYER_WORLD | Globals.LAYER_PLAYER | Globals.LAYER_ENEMY
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.4

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.72
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)

	_visual = _make_visual()
	add_child(_visual)

	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat.albedo_color = Color(1.0, 0.45, 0.25, 0.9)
	_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	_fire_t = randf_range(0.6, 1.8)


func _make_visual() -> CharVisual:
	var w: String = ["rifle", "smg", "rifle"][randi() % 3]
	return CharacterFactory.create("terrorist", {"weapon": w})


func setup(p: Player, points: Array = [], world: Node3D = null) -> void:
	player = p
	fx_root = world
	patrol_points = points
	if patrol_points.size() > 0:
		_last_seen = patrol_points[0]


func _physics_process(delta: float) -> void:
	if dead:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	if player == null or not player.alive:
		_state_patrol(delta)
		move_and_slide()
		_animate(delta)
		return

	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	var can_see := _can_see_player(dist)

	if can_see:
		_see_t += delta
		_lost_t = 0.0
		_last_seen = player.global_position
		if _see_t > 0.28 and dist < view_range and (state != "combat"):
			state = "combat"
			if Audio:
				Audio.play_3d(fx_root, "alert", global_position + Vector3(0, 1.6, 0), -8.0)
	else:
		_see_t = 0.0
		if state == "combat":
			_lost_t += delta
			if _lost_t > 3.5:
				state = "search"
				_wait = 2.5

	match state:
		"patrol":
			_state_patrol(delta)
		"search":
			_state_search(delta)
		"combat":
			_state_combat(delta, to_player, dist, can_see)

	move_and_slide()
	_animate(delta)

	if _flash_t > 0.0:
		_flash_t -= delta


func _state_patrol(delta: float) -> void:
	if patrol_points.is_empty():
		velocity.x = lerpf(velocity.x, 0.0, delta * 5.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 5.0)
		return
	if _wait > 0.0:
		_wait -= delta
		velocity.x = lerpf(velocity.x, 0.0, delta * 6.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 6.0)
		return
	var target: Vector3 = patrol_points[_point_i]
	var d := target - global_position
	d.y = 0.0
	if d.length() < 2.0:
		_point_i = (_point_i + 1) % patrol_points.size()
		_wait = randf_range(1.2, 3.2)
		return
	_move_towards(d.normalized(), move_speed * 0.62, delta)
	_face(d, delta)


func _state_search(delta: float) -> void:
	var d := _last_seen - global_position
	d.y = 0.0
	if d.length() > 2.0:
		_move_towards(d.normalized(), move_speed * 0.85, delta)
		_face(d, delta)
	else:
		_wait -= delta
		if _wait <= 0.0:
			state = "patrol"


func _state_combat(delta: float, to_player: Vector3, dist: float, can_see: bool) -> void:
	if dist > 0.2:
		_face(to_player, delta)
	if not can_see:
		var d := _last_seen - global_position
		d.y = 0.0
		if d.length() > 2.0:
			_move_towards(d.normalized(), move_speed, delta)
		else:
			velocity.x = lerpf(velocity.x, 0.0, delta * 5.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 5.0)
		return

	var forward := to_player.normalized()
	var strafe := forward.cross(Vector3.UP).normalized() * _strafe
	_strafe_t -= delta
	if _strafe_t <= 0.0:
		_strafe_t = randf_range(1.6, 3.4)
		_strafe = -_strafe

	var move := Vector3.ZERO
	if dist > preferred_range + 4.0:
		move = forward + strafe * 0.35
	elif dist < preferred_range - 4.0:
		move = -forward + strafe * 0.5
	else:
		move = strafe * 0.8
	_move_towards(move.normalized(), move_speed, delta)

	_fire_t -= delta
	if _fire_t <= 0.0 and can_see:
		_fire_t = fire_delay * randf_range(0.85, 1.25)
		_shoot_at_player()


func _move_towards(dir: Vector3, speed: float, delta: float) -> void:
	# cheap wall avoidance: probe two side rays and bend the path
	var probe := global_position + Vector3(0, 0.9, 0)
	var space := get_world_3d().direct_space_state
	var ahead := dir * 1.8
	var q := PhysicsRayQueryParameters3D.create(probe, probe + ahead + Vector3(0, 0.2, 0), Globals.LAYER_WORLD)
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		var side := dir.cross(Vector3.UP).normalized()
		dir = (dir * 0.3 + side * _strafe * 0.9).normalized()
		if _stuck_t > 1.0:
			_strafe = -_strafe
			_stuck_t = 0.0

	var target := dir * speed
	velocity.x = lerpf(velocity.x, target.x, clampf(delta * 7.0, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, target.z, clampf(delta * 7.0, 0.0, 1.0))

	if Vector2(velocity.x, velocity.z).length() < 0.4:
		_stuck_t += delta
	else:
		_stuck_t = 0.0


func _face(dir: Vector3, delta: float) -> void:
	if dir.length() < 0.05:
		return
	var want := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, want, clampf(delta * 8.0, 0.0, 1.0))


func _animate(delta: float) -> void:
	if _visual == null:
		return
	var s := Vector2(velocity.x, velocity.z).length()
	_visual.animate(delta, s, state == "combat")


func _can_see_player(dist: float) -> bool:
	if dist > view_range:
		return false
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 1.55, 0)
	var to := player.global_position + Vector3(0, 1.25, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to, Globals.LAYER_WORLD)
	var hit := space.intersect_ray(q)
	return hit.is_empty()


func _shoot_at_player() -> void:
	if fx_root == null or player == null:
		return
	var from := global_position + Vector3(0, 1.45, 0) + (-global_transform.basis.z) * 0.55
	var to := player.global_position + Vector3(0, 1.2, 0)
	var dir := (to - from).normalized()
	var dist := from.distance_to(to)
	var spread := accuracy * clampf(1.0 + dist / 40.0, 1.0, 2.2)
	dir = dir.rotated(Vector3.UP, randf_range(-spread, spread))
	dir = dir.rotated(global_transform.basis.x, randf_range(-spread, spread))

	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 90.0, Globals.LAYER_WORLD | Globals.LAYER_PLAYER)
	var hit := space.intersect_ray(q)
	var end := from + dir * 90.0
	if not hit.is_empty():
		end = hit.position
		var col: Object = hit.collider
		if col is Player:
			(col as Player).take_damage(damage, from)
			_spawn_blood(end)
	_tracer(from, end)
	_muzzle(from)
	if Audio:
		Audio.play_3d(fx_root, "enemy_shot", from, -7.0)


func _tracer(from: Vector3, to: Vector3) -> void:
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
	mi.look_at(to, Vector3.UP)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1.0, 1.0, 0.2), 0.08)
	tw.tween_callback(mi.queue_free)


func _muzzle(at: Vector3) -> void:
	if fx_root == null:
		return
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = 2.5
	l.omni_range = 5.0
	l.position = at
	fx_root.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.07)
	tw.tween_callback(l.queue_free)


func _spawn_blood(at: Vector3) -> void:
	if fx_root == null:
		return
	var p := CPUParticles3D.new()
	p.amount = 10
	p.lifetime = 0.4
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -9, 0)
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.13
	p.color = Color(0.55, 0.05, 0.05)
	var sm := SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.14
	p.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.6, 0.06, 0.06)
	p.material_override = m
	p.position = at
	fx_root.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func take_damage(amount: float, at: Vector3 = Vector3.ZERO, headshot: bool = false) -> void:
	if dead:
		return
	health -= amount
	_flash_t = 0.12
	if _visual != null:
		_visual.flash_hit()
	damaged.emit(self)
	if Audio:
		Audio.play_3d(fx_root, "hit", at, -10.0)
	if health <= 0.0:
		_die(headshot)


func _die(_headshot: bool = false) -> void:
	if dead:
		return
	dead = true
	collision_layer = 0
	collision_mask = Globals.LAYER_WORLD
	velocity = Vector3.ZERO
	if _visual != null:
		_visual.set_dead()
	_drop_loot()
	died.emit(self)
	var tw := create_tween()
	tw.tween_interval(14.0)
	tw.tween_callback(queue_free)


func _drop_loot() -> void:
	var r := randf()
	var drop: Pickup = null
	if r < 0.35:
		drop = Pickup.new()
		drop.kind = "ammo"
		drop.amount = 60
	elif r < 0.62:
		drop = Pickup.new()
		drop.kind = "health"
		drop.amount = 30
	elif r < 0.75:
		drop = Pickup.new()
		drop.kind = "armor"
		drop.amount = 25
	if drop != null and fx_root != null:
		drop.position = global_position + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
		fx_root.add_child(drop)
