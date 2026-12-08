extends Node3D
## Game flow: menu -> intro -> play -> pause / death / victory.

var state: String = "menu"

var _world: Node3D
var _player: Player
var _hud: Hud
var _boss: Boss
var _eva: Node3D
var _clues: Array = []
var _enemies: Array = []

var _stage: String = "clues"
var _clue_count: int = 0
var _kills: int = 0
var _elapsed: float = 0.0
var _obj_t: float = 0.0
var _skip_intro: bool = false
var _built: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_hud = Hud.new()
	_hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud)
	_hud.start_game.connect(_start)
	_hud.resume_game.connect(_resume)
	_hud.restart_game.connect(_restart)
	_hud.to_menu.connect(_to_menu)
	_hud.quit_game.connect(func(): get_tree().quit())
	_hud.models_toggled.connect(_on_models_toggled)
	_hud.show_menu()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Handy while iterating: `godot -- --autostart` jumps straight into the game.
	if "--screenshots" in OS.get_cmdline_user_args():
		_capture_screenshots()
	elif "--autostart" in OS.get_cmdline_user_args():
		_start()


func _capture_screenshots() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://assets/screenshots/menu.png")
	_start()
	await get_tree().process_frame
	_skip_intro = true
	_player.global_position = Vector3(0.0, 0.1, 100.0)
	_player._yaw = -0.18
	_player._pitch = -0.04
	for _i in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://assets/screenshots/gameplay.png")
	_player.global_position = WorldBuilder.AREA2 + Vector3(-14.0, 0.1, 12.0)
	_player._yaw = -0.82
	_player._pitch = -0.05
	_player.set_aiming(true)
	for _i in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://assets/screenshots/hospital.png")
	_player.set_aiming(false)
	_player.global_position = WorldBuilder.HQ + Vector3(0.0, 0.1, 14.0)
	_player._yaw = 0.0
	_player._pitch = -0.06
	for _i in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://assets/screenshots/boss.png")
	_player.global_position = WorldBuilder.HQ + Vector3(0.0, 0.1, -9.8)
	_player._yaw = 0.0
	_player._pitch = -0.04
	for _i in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://assets/screenshots/eva.png")
	print("SCREENSHOTS_DONE")
	get_tree().quit()


func _setup_input() -> void:
	_add_keys("move_forward", [KEY_W, KEY_UP])
	_add_keys("move_back", [KEY_S, KEY_DOWN])
	_add_keys("move_left", [KEY_A, KEY_LEFT])
	_add_keys("move_right", [KEY_D, KEY_RIGHT])
	_add_keys("jump", [KEY_SPACE])
	_add_keys("sprint", [KEY_SHIFT])
	_add_keys("reload", [KEY_R])
	_add_keys("interact", [KEY_E])
	_add_keys("pause", [KEY_ESCAPE])
	_add_keys("fire", [KEY_J])
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("fire", mb)


func _add_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# ------------------------------------------------------------------- flow

func _start() -> void:
	if not _built:
		_build_world()
		_built = true
	_reset_mission()
	_play_intro()


func _reset_mission() -> void:
	Globals.eva_free = false
	Globals.boss_dead = false
	_stage = "clues"
	_clue_count = 0
	_kills = 0
	_elapsed = 0.0
	_player.reset_body(WorldBuilder.SPAWN, 0.0)
	_player.active = false
	_hud.set_clues(0)
	_hud.hide_boss()
	_hud.set_objective(Globals.t("obj_find_clues"), _clue_target(), true)


func _play_intro() -> void:
	state = "intro"
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_skip_intro = false
	if "--autostart" in OS.get_cmdline_user_args():
		_begin_play()
		return
	var lines := ["intro1", "intro2", "intro3", "intro4"]
	for key in lines:
		_hud.show_intro(Globals.t(key))
		await get_tree().create_timer(3.4, true).timeout
		if _skip_intro or not is_inside_tree():
			break
	if not is_inside_tree():
		return
	_begin_play()


func _begin_play() -> void:
	state = "play"
	get_tree().paused = false
	_player.active = true
	_hud.show_game()
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Audio.start_ambient()
	_hud.show_subtitle(Globals.t("radio_start"), 5.0)


func _pause() -> void:
	if state != "play":
		return
	state = "pause"
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud.show_pause()


func _resume() -> void:
	if state != "pause":
		return
	state = "play"
	get_tree().paused = false
	_hud.show_game()
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _to_menu() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_models_toggled() -> void:
	if _built:
		_restart()


func _unhandled_input(event: InputEvent) -> void:
	if state == "intro":
		if (event is InputEventKey and (event as InputEventKey).pressed) \
				or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
				or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
			_skip_intro = true
		return
	if event.is_action_pressed("pause"):
		if state == "play":
			_pause()
		elif state == "pause":
			_resume()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- building

func _build_world() -> void:
	_world = Node3D.new()
	_world.name = "World"
	add_child(_world)
	var info := WorldBuilder.build(_world)
	_clues = info["clues"]

	_player = Player.new()
	_player.fx_root = _world
	_world.add_child(_player)
	_player.reset_body(WorldBuilder.SPAWN, 0.0)
	_player.died.connect(_on_player_died)
	_player.interact_pressed.connect(_on_interact)
	_hud.bind_player(_player)

	for c in _clues:
		c.collected.connect(_on_clue)

	# district squads
	for i in 3:
		var center: Vector3 = [WorldBuilder.AREA1, WorldBuilder.AREA2, WorldBuilder.AREA3][i]
		var pts := _patrol_ring(center, 15.0, 4)
		for k in 4:
			var offset := Vector3(cos(k * 1.7) * 5.0, 0.3, sin(k * 1.7) * 5.0)
			_spawn_enemy(center + offset, pts)
	# loose patrols on the main road
	for i in 3:
		var c := Vector3(-40.0 + i * 40.0, 0.3, 20.0 - i * 35.0)
		_spawn_enemy(c, _patrol_ring(c, 18.0, 4))

	# compound guards
	for k in 3:
		var gpos := WorldBuilder.HQ + Vector3(-10.0 + k * 10.0, 0.3, 8.0)
		_spawn_enemy(gpos, _patrol_ring(WorldBuilder.HQ, 10.0, 4))

	_boss = Boss.new()
	_boss.position = WorldBuilder.HQ + Vector3(0, 0.4, -4.0)
	_boss.setup(_player, _patrol_ring(WorldBuilder.HQ, 10.0, 4), _world)
	_boss.taunt.connect(_on_taunt)
	_boss.summon_requested.connect(_on_summon)
	_boss.boss_died.connect(_on_boss_died)
	_boss.died.connect(_on_enemy_died)
	_world.add_child(_boss)
	_enemies.append(_boss)

	_eva = _world.find_child("Eva", true, false) as Node3D
	_hud.set_world_objects(_enemies, _clues)
	_hud.set_map_data(info.get("building_rects", []), info.get("road_lines", []))


func _patrol_ring(center: Vector3, radius: float, count: int) -> Array:
	var pts: Array = []
	for i in count:
		var a := TAU * float(i) / float(count)
		pts.append(Vector3(center.x + cos(a) * radius, 0.25, center.z + sin(a) * radius))
	return pts


func _spawn_enemy(pos: Vector3, points: Array) -> Terrorist:
	var e := Terrorist.new()
	e.position = pos
	e.setup(_player, points, _world)
	e.died.connect(_on_enemy_died)
	_world.add_child(e)
	_enemies.append(e)
	_hud.set_world_objects(_enemies, _clues)
	return e


# ----------------------------------------------------------------- events

func _on_taunt(key: String) -> void:
	_hud.show_subtitle(Globals.t(key), 4.5)


func _on_clue(c: Clue) -> void:
	_clue_count += 1
	_hud.set_clues(_clue_count)
	_hud.show_subtitle(Globals.t("clue%d_lore" % (c.index + 1)), 6.0)
	if Audio:
		Audio.play_ui("pickup", -2.0)
	if _clue_count >= 3:
		if _stage == "clues":
			_stage = "hq"
			await get_tree().create_timer(6.2).timeout
			if is_inside_tree() and _stage == "hq":
				_hud.show_subtitle(Globals.t("radio_all"), 6.0)
	else:
		await get_tree().create_timer(6.4).timeout
		if is_inside_tree() and _stage == "clues":
			_hud.show_subtitle(Globals.t("radio_clue"), 4.0)


func _on_enemy_died(e: Terrorist) -> void:
	if e == _boss:
		return
	_kills += 1
	_hud.show_kill(_kills)
	if Audio:
		Audio.play_3d(_world, "hit", e.global_position + Vector3(0, 1, 0), -6.0)


func _on_boss_died() -> void:
	_kills += 1
	_hud.show_kill(_kills)
	Globals.boss_dead = true
	Globals.eva_free = true
	_stage = "rescue"
	_hud.hide_boss()
	_open_cage()
	_hud.show_subtitle(Globals.t("don_dead"), 3.5)
	await get_tree().create_timer(4.0).timeout
	if is_inside_tree() and state == "play":
		_hud.show_subtitle(Globals.t("radio_rescue"), 4.5)


func _on_summon(count: int) -> void:
	for i in count:
		var pos := WorldBuilder.HQ + Vector3(-6.0 + i * 6.0, 0.3, 17.0)
		var e := _spawn_enemy(pos, _patrol_ring(WorldBuilder.HQ, 9.0, 4))
		if e.player == null:
			e.setup(_player, _patrol_ring(WorldBuilder.HQ, 9.0, 4), _world)


func _open_cage() -> void:
	if _world == null:
		return
	var cage := _world.find_child("Cage", true, false) as Node3D
	if cage == null:
		return
	var lock_body := cage.get_node_or_null("CageLock") as Node
	if lock_body != null:
		lock_body.queue_free()
	var bars := cage.get_node_or_null("Bars") as Node3D
	if bars == null:
		return
	var tw := create_tween()
	tw.tween_property(bars, "position:y", 4.2, 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _on_interact(target: Node3D) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target.is_in_group("clue") and target is Clue:
		(target as Clue).collect()
	elif target.is_in_group("eva"):
		_rescue()


func _rescue() -> void:
	if state != "play":
		return
	state = "won"
	_player.active = false
	_player.set_fire(false)
	_hud.show_subtitle(Globals.t("eva_free"), 3.0)
	get_tree().paused = true
	await get_tree().create_timer(3.0, true).timeout
	if not is_inside_tree():
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud.hide_boss()
	_hud.show_win({
		"time": _elapsed,
		"kills": _kills,
		"accuracy": 0.0 if _player.shots_fired == 0 else 100.0 * float(_player.shots_hit) / float(_player.shots_fired),
	})


func _on_player_died() -> void:
	if state == "over" or state == "won":
		return
	state = "dying"
	await get_tree().create_timer(1.4).timeout
	if not is_inside_tree():
		return
	state = "over"
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hud.show_over()


# ------------------------------------------------------------------ update

func _process(delta: float) -> void:
	if state != "play":
		return
	_elapsed += delta
	if _boss != null and _stage == "boss":
		_hud.set_boss(_boss.health / _boss.max_health)

	if _eva != null:
		var v := _eva.get_meta("visual", null) as CharVisual
		if v != null:
			v.animate(delta, 0.0, false)

	if (_stage == "hq" or _stage == "clues") and _player != null and _boss != null and not _boss.dead:
		if _player.global_position.distance_to(WorldBuilder.HQ) < 42.0:
			var early := _stage == "clues"
			_stage = "boss"
			_hud.set_boss(_boss.health / _boss.max_health)
			_on_taunt("need_clues_hq" if early else "don_taunt1")

	_obj_t -= delta
	if _obj_t <= 0.0:
		_obj_t = 0.2
		_update_objective()


func _update_objective() -> void:
	match _stage:
		"clues":
			var best: Clue = null
			var bd := 1.0e9
			for c in _clues:
				var cc := c as Clue
				if cc == null or cc.taken:
					continue
				var d := _player.global_position.distance_to(cc.global_position)
				if d < bd:
					bd = d
					best = cc
			_hud.set_objective(Globals.t("obj_find_clues"), _clue_target(), best != null)
		"hq":
			_hud.set_objective(Globals.t("obj_go_hq"), WorldBuilder.HQ, true)
		"boss":
			_hud.set_objective(Globals.t("obj_kill_boss"), _boss.global_position if _boss != null else WorldBuilder.HQ, _boss != null and not _boss.dead)
		"rescue":
			_hud.set_objective(Globals.t("obj_rescue"), _eva.global_position if _eva != null else WorldBuilder.HQ, true)
		_:
			_hud.set_objective(Globals.t("obj_done"), WorldBuilder.HQ, false)


func _clue_target() -> Vector3:
	for c in _clues:
		var cc := c as Clue
		if cc != null and not cc.taken:
			return cc.global_position
	return WorldBuilder.HQ
