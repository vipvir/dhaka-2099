class_name Hud
extends CanvasLayer
## Free Fire-style HUD: square satellite radar, degree compass, weapon silhouette cards,
## bottom-center HP/Armor bar, hit/kill feed, settings, menus and mobile touch controls.

signal start_game
signal resume_game
signal restart_game
signal to_menu
signal quit_game
signal models_toggled

var player: Player = null
var radar: Radar
var crosshair: Crosshair
var compass: CompassBar

var _root: Control
var _hud: Control
var _menu: Control
var _pause: Control
var _over: Control
var _win: Control
var _intro: Control
var _ctrl_panel: Control
var _settings_panel: Control

var _lbl_title: Label
var _lbl_subtitle: Label
var _lbl_tagline: Label
var _lbl_controls: Label
var _btn_start: Button
var _btn_controls: Button
var _btn_settings: Button
var _btn_quit: Button
var _btn_lang: Button
var _btn_models: Button
var _btn_resume: Button
var _btn_pause_settings: Button
var _btn_restart: Button
var _btn_menu: Button
var _btn_retry: Button
var _btn_over_menu: Button
var _btn_win_menu: Button
var _btn_lang_pause: Button
var _lbl_pause: Label
var _lbl_over: Label
var _lbl_win: Label
var _lbl_stats: Label

var _lbl_hp: Label
var _lbl_armor: Label
var _hp_fill: ColorRect
var _armor_fill: ColorRect
var _lbl_objective: Label
var _lbl_clues: Label
var _lbl_alive: Label
var _ammo_panel: Panel
var _lbl_weapon: Label
var _lbl_ammo: Label
var _lbl_slots: Label
var _lbl_status: Label
var _weapon_icon: WeaponIcon
var _lbl_compass_dist: Label
var _lbl_prompt: Label
var _lbl_hit: Label
var _lbl_kill: Label
var _lbl_menu_sub: Label
var _vignette: ColorRect
var _boss_panel: Panel
var _boss_fill: ColorRect
var _boss_label: Label

var _stick: VirtualStick
var _btn_fire: TouchButton
var _btn_aim: TouchButton
var _btn_jump: TouchButton
var _btn_reload: TouchButton
var _btn_interact: TouchButton
var _btn_weapon: TouchButton
var _look_pad: LookPad

var _intro_label: Label
var _target: Vector3 = Vector3.ZERO
var _has_target: bool = false
var _sub_t: float = 0.0
var _hit_t: float = 0.0
var _kill_t: float = 0.0
var _reload_tw: Tween = null
var _clue_count: int = 0
var _alive_count: int = 0
var _kills_count: int = 0
var _touch_ui: bool = false


func _ready() -> void:
	layer = 10
	_touch_ui = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UI.theme()
	add_child(_root)
	_build_hud()
	_build_menu()
	_build_pause()
	_build_over()
	_build_win()
	_build_intro()
	_build_settings()
	Globals.language_changed.connect(_apply_language)
	_apply_language()


func _on_start_pressed() -> void:
	Audio.play_ui("click")
	start_game.emit()


func _on_controls_pressed() -> void:
	Audio.play_ui("click")
	_ctrl_panel.visible = true


func _on_settings_pressed() -> void:
	Audio.play_ui("click")
	_refresh_settings_ui()
	_settings_panel.visible = true


func _on_quit_pressed() -> void:
	quit_game.emit()


func _on_back_pressed() -> void:
	_ctrl_panel.visible = false


func _on_settings_back_pressed() -> void:
	Audio.play_ui("click")
	_settings_panel.visible = false


func _on_lang_pressed() -> void:
	Globals.toggle_lang()


func _on_resume_pressed() -> void:
	resume_game.emit()


func _on_restart_pressed() -> void:
	restart_game.emit()


func _on_menu_pressed() -> void:
	to_menu.emit()


func _on_fire_down() -> void:
	if player != null:
		player.set_fire(true)


func _on_fire_up() -> void:
	if player != null:
		player.set_fire(false)


func _on_aim_down() -> void:
	if player != null:
		player.set_aiming(true)


func _on_aim_up() -> void:
	if player != null:
		player.set_aiming(false)


func _on_jump_down() -> void:
	if player != null:
		player.request_jump()


func _on_reload_down() -> void:
	if player != null:
		player.start_reload()


func _on_interact_down() -> void:
	if player != null:
		player.interact_now()


func _on_weapon_down() -> void:
	if player != null:
		player.cycle_weapon()


# ------------------------------------------------------------------ builders

func _full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0


func _anchor(c: Control, ax: float, ay: float, x: float, y: float, w: float, h: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = x
	c.offset_top = y
	c.offset_right = x + w
	c.offset_bottom = y + h


func _bar(parent: Control, x: float, y: float, w: float, h: float, color: Color) -> Array:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.08, 0.10, 0.78)
	bg.position = Vector2(x, y)
	bg.size = Vector2(w, h)
	parent.add_child(bg)
	var fill := ColorRect.new()
	fill.color = color
	fill.position = Vector2(x, y)
	fill.size = Vector2(w, h)
	parent.add_child(fill)
	var lbl := UI.label("", 12)
	lbl.position = Vector2(x + 6, y - 1)
	lbl.size = Vector2(w - 12, h)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(lbl)
	return [fill, lbl]


func _build_hud() -> void:
	_hud = Control.new()
	_full(_hud)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hud)

	_vignette = UI.fill_rect(Color(0.75, 0.05, 0.05, 0.0))
	_full(_vignette)
	_hud.add_child(_vignette)

	# Top-Left: Free Fire Square Satellite Radar
	radar = Radar.new()
	_anchor(radar, 0, 0, 16, 16, 152, 152)
	_hud.add_child(radar)

	# Kill banner under radar
	_lbl_kill = UI.label("", 16, Color(1.0, 0.85, 0.25))
	_lbl_kill.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_lbl_kill.add_theme_constant_override("shadow_offset_x", 1)
	_lbl_kill.add_theme_constant_override("shadow_offset_y", 2)
	_anchor(_lbl_kill, 0, 0, 16, 174, 240, 26)
	_hud.add_child(_lbl_kill)

	# Top-Center: Scrolling Free Fire Degree Compass + Target Distance
	compass = CompassBar.new()
	_anchor(compass, 0.5, 0, -220, 12, 440, 34)
	_hud.add_child(compass)
	_lbl_compass_dist = UI.label("", 14, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_compass_dist.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_lbl_compass_dist.add_theme_constant_override("shadow_offset_x", 1)
	_lbl_compass_dist.add_theme_constant_override("shadow_offset_y", 1)
	_anchor(_lbl_compass_dist, 0.5, 0, -70, 46, 140, 20)
	_hud.add_child(_lbl_compass_dist)

	# Boss bar (under compass)
	_boss_panel = UI.panel(Color(0.05, 0.06, 0.08, 0.78), Color(0.9, 0.25, 0.2, 0.75), 6)
	_anchor(_boss_panel, 0.5, 0, -220, 70, 440, 44)
	_hud.add_child(_boss_panel)
	_boss_panel.visible = false
	_boss_label = UI.label(Globals.t("boss_name"), 14, Color(1.0, 0.65, 0.45))
	_boss_label.position = Vector2(10, 2)
	_boss_panel.add_child(_boss_label)
	var bbg := ColorRect.new()
	bbg.color = Color(0.08, 0.05, 0.05, 0.9)
	bbg.position = Vector2(10, 24)
	bbg.size = Vector2(420, 12)
	_boss_panel.add_child(bbg)
	_boss_fill = ColorRect.new()
	_boss_fill.color = Color(0.88, 0.16, 0.14)
	_boss_fill.position = Vector2(10, 24)
	_boss_fill.size = Vector2(420, 12)
	_boss_panel.add_child(_boss_fill)

	# Top-Right: Alive/Kills Counter Pill
	var alive_p := UI.panel(Color(0.06, 0.08, 0.10, 0.78), Color(0.7, 0.78, 0.85, 0.45), 6)
	_anchor(alive_p, 1, 0, -250, 14, 234, 32)
	_hud.add_child(alive_p)
	_lbl_alive = UI.label("ALIVE 19  |  KILLS 0", 14, Color(0.96, 0.96, 0.94), HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_alive.position = Vector2(6, 5)
	_lbl_alive.size = Vector2(222, 22)
	alive_p.add_child(_lbl_alive)

	# Top-Right: Weapon Silhouette & Ammo Card (Free Fire style)
	_ammo_panel = UI.panel(Color(0.06, 0.08, 0.11, 0.78), Color(0.75, 0.82, 0.90, 0.48), 6)
	_anchor(_ammo_panel, 1, 0, -250, 52, 234, 88)
	_hud.add_child(_ammo_panel)
	_lbl_ammo = UI.label("30 / 150", 24, UI.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_ammo.position = Vector2(12, 6)
	_lbl_ammo.size = Vector2(120, 30)
	_ammo_panel.add_child(_lbl_ammo)
	_weapon_icon = WeaponIcon.new()
	_weapon_icon.position = Vector2(126, 6)
	_weapon_icon.size = Vector2(98, 34)
	_ammo_panel.add_child(_weapon_icon)
	_lbl_weapon = UI.label("", 13, UI.ACCENT, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_weapon.position = Vector2(12, 38)
	_lbl_weapon.size = Vector2(210, 18)
	_ammo_panel.add_child(_lbl_weapon)
	_lbl_slots = UI.label("[1:AR] 2:SG", 12, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT)
	_lbl_slots.position = Vector2(12, 58)
	_lbl_slots.size = Vector2(130, 18)
	_ammo_panel.add_child(_lbl_slots)
	_lbl_status = UI.label("", 12, UI.DANGER, HORIZONTAL_ALIGNMENT_RIGHT)
	_lbl_status.position = Vector2(128, 58)
	_lbl_status.size = Vector2(96, 18)
	_ammo_panel.add_child(_lbl_status)

	# Top-Right below weapon card: Objective Box
	var obj := UI.panel(Color(0.06, 0.08, 0.10, 0.72), Color(0.85, 0.62, 0.25, 0.45), 6)
	_anchor(obj, 1, 0, -250, 146, 234, 76)
	_hud.add_child(obj)
	_lbl_objective = UI.label("", 13)
	_lbl_objective.position = Vector2(10, 6)
	_lbl_objective.size = Vector2(214, 42)
	_lbl_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj.add_child(_lbl_objective)
	_lbl_clues = UI.label("", 13, UI.ACCENT)
	_lbl_clues.position = Vector2(10, 50)
	obj.add_child(_lbl_clues)

	# Bottom-Center: Sleek Free Fire HP & Armor Bar
	var hp_panel := UI.panel(Color(0.05, 0.06, 0.08, 0.76), Color(0.8, 0.85, 0.9, 0.35), 6)
	_anchor(hp_panel, 0.5, 1, -185, -58, 370, 48)
	_hud.add_child(hp_panel)
	var ar := _bar(hp_panel, 10, 5, 350, 14, Color(0.28, 0.68, 0.96))
	_armor_fill = ar[0]
	_lbl_armor = ar[1]
	_lbl_armor.add_theme_font_size_override("font_size", 11)
	var hp := _bar(hp_panel, 10, 22, 350, 20, Color(0.94, 0.94, 0.92))
	_hp_fill = hp[0]
	_lbl_hp = hp[1]
	_lbl_hp.add_theme_color_override("font_color", Color(0.08, 0.08, 0.10))

	# Crosshair
	crosshair = Crosshair.new()
	_anchor(crosshair, 0.5, 0.5, -40, -40, 80, 80)
	_hud.add_child(crosshair)

	# Floating hit damage
	_lbl_hit = UI.label("", 18, Color(1.0, 0.85, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_hit.add_theme_constant_override("outline_size", 3)
	_lbl_hit.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_anchor(_lbl_hit, 0.5, 0.5, -140, -78, 280, 30)
	_hud.add_child(_lbl_hit)

	# Prompt
	_lbl_prompt = UI.label("", 17, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_prompt.add_theme_constant_override("outline_size", 3)
	_lbl_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_anchor(_lbl_prompt, 0.5, 0.5, -240, 58, 480, 30)
	_hud.add_child(_lbl_prompt)

	# Subtitles
	_lbl_subtitle = UI.label("", 18, Color(0.98, 0.95, 0.86), HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_subtitle.add_theme_constant_override("outline_size", 3)
	_lbl_subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_anchor(_lbl_subtitle, 0.5, 1, -400, -138, 800, 68)
	_lbl_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hud.add_child(_lbl_subtitle)

	if _touch_ui:
		_anchor(_lbl_subtitle, 0.5, 1, -360, -210, 720, 68)
		_build_touch()


func _build_touch() -> void:
	_look_pad = LookPad.new()
	_look_pad.anchor_left = 0.5
	_look_pad.anchor_right = 1.0
	_look_pad.anchor_top = 0.0
	_look_pad.anchor_bottom = 1.0
	_look_pad.offset_left = 0
	_look_pad.offset_right = 0
	_look_pad.offset_top = 0
	_look_pad.offset_bottom = 0
	_hud.add_child(_look_pad)

	_stick = VirtualStick.new()
	_anchor(_stick, 0, 1, 28, -220, 186, 186)
	_stick.changed.connect(_on_stick)
	_hud.add_child(_stick)

	_btn_fire = TouchButton.new()
	_btn_fire.text = "FIRE"
	_btn_fire.radius = 52
	_anchor(_btn_fire, 1, 1, -180, -196, 104, 104)
	_btn_fire.pressed_down.connect(_on_fire_down)
	_btn_fire.released.connect(_on_fire_up)
	_hud.add_child(_btn_fire)

	_btn_aim = TouchButton.new()
	_btn_aim.text = "AIM"
	_btn_aim.radius = 38
	_anchor(_btn_aim, 1, 1, -104, -290, 76, 76)
	_btn_aim.pressed_down.connect(_on_aim_down)
	_btn_aim.released.connect(_on_aim_up)
	_hud.add_child(_btn_aim)

	_btn_jump = TouchButton.new()
	_btn_jump.text = "JUMP"
	_btn_jump.radius = 38
	_anchor(_btn_jump, 1, 1, -280, -240, 76, 76)
	_btn_jump.pressed_down.connect(_on_jump_down)
	_hud.add_child(_btn_jump)

	_btn_reload = TouchButton.new()
	_btn_reload.text = "REL"
	_btn_reload.radius = 34
	_anchor(_btn_reload, 1, 1, -286, -138, 68, 68)
	_btn_reload.pressed_down.connect(_on_reload_down)
	_hud.add_child(_btn_reload)

	_btn_interact = TouchButton.new()
	_btn_interact.text = "[E]"
	_btn_interact.radius = 34
	_anchor(_btn_interact, 1, 1, -372, -148, 68, 68)
	_btn_interact.pressed_down.connect(_on_interact_down)
	_hud.add_child(_btn_interact)

	_btn_weapon = TouchButton.new()
	_btn_weapon.text = "GUN"
	_btn_weapon.radius = 34
	_anchor(_btn_weapon, 1, 1, -206, -304, 68, 68)
	_btn_weapon.pressed_down.connect(_on_weapon_down)
	_hud.add_child(_btn_weapon)


func _menu_bg(parent: Control) -> void:
	var bg := UI.fill_rect(Color(0.03, 0.04, 0.05, 0.94))
	_full(bg)
	parent.add_child(bg)


func _build_menu() -> void:
	_menu = Control.new()
	_full(_menu)
	_root.add_child(_menu)
	_menu_bg(_menu)

	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(420, 0)
	center.add_child(v)

	_lbl_title = UI.label(Globals.t("game_title"), 68, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_lbl_title)
	_lbl_menu_sub = UI.label(Globals.t("game_subtitle"), 24, Color(0.85, 0.85, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_lbl_menu_sub)
	_lbl_tagline = UI.label(Globals.t("tagline"), 15, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_lbl_tagline)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	v.add_child(gap)

	_btn_start = UI.button(Globals.t("btn_start"))
	_btn_start.custom_minimum_size = Vector2(0, 52)
	_btn_start.pressed.connect(_on_start_pressed)
	v.add_child(_btn_start)

	_btn_controls = UI.button(Globals.t("btn_howto"))
	_btn_controls.pressed.connect(_on_controls_pressed)
	v.add_child(_btn_controls)

	_btn_settings = UI.button(Globals.t("btn_settings"))
	_btn_settings.pressed.connect(_on_settings_pressed)
	v.add_child(_btn_settings)

	_btn_quit = UI.button(Globals.t("btn_quit"))
	_btn_quit.pressed.connect(_on_quit_pressed)
	v.add_child(_btn_quit)

	_lbl_controls = UI.label(Globals.t("menu_tip"), 14, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_controls.custom_minimum_size = Vector2(460, 0)
	v.add_child(_lbl_controls)

	_btn_lang = UI.button("", 16)
	_btn_lang.custom_minimum_size = Vector2(190, 44)
	_anchor(_btn_lang, 1, 0, -212, 22, 190, 44)
	_btn_lang.pressed.connect(_on_lang_pressed)
	_menu.add_child(_btn_lang)

	_btn_models = UI.button("", 14)
	_btn_models.custom_minimum_size = Vector2(190, 40)
	_anchor(_btn_models, 1, 0, -212, 74, 190, 40)
	_btn_models.pressed.connect(_toggle_models)
	_menu.add_child(_btn_models)

	# controls modal
	_ctrl_panel = Control.new()
	_full(_ctrl_panel)
	_ctrl_panel.visible = false
	_menu.add_child(_ctrl_panel)
	var dim := UI.fill_rect(Color(0, 0, 0, 0.75))
	_full(dim)
	_ctrl_panel.add_child(dim)
	var box := UI.panel()
	_anchor(box, 0.5, 0.5, -390, -190, 780, 380)
	_ctrl_panel.add_child(box)
	var t1 := UI.label(Globals.t("btn_howto"), 26, UI.ACCENT)
	t1.position = Vector2(24, 18)
	box.add_child(t1)
	var kb := UI.label(Globals.t("controls_kb"), 17)
	kb.position = Vector2(24, 70)
	kb.size = Vector2(730, 120)
	kb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(kb)
	var tc := UI.label(Globals.t("controls_touch"), 16, UI.TEXT_DIM)
	tc.position = Vector2(24, 210)
	tc.size = Vector2(730, 80)
	tc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(tc)
	var back := UI.button(Globals.t("btn_back"))
	back.position = Vector2(24, 310)
	back.custom_minimum_size = Vector2(200, 44)
	back.pressed.connect(_on_back_pressed)
	box.add_child(back)

	_ctrl_panel.set_meta("kb", kb)
	_ctrl_panel.set_meta("tc", tc)
	_ctrl_panel.set_meta("title", t1)
	_ctrl_panel.set_meta("back", back)


func _build_settings() -> void:
	_settings_panel = Control.new()
	_full(_settings_panel)
	_settings_panel.visible = false
	_root.add_child(_settings_panel)
	var dim := UI.fill_rect(Color(0, 0, 0, 0.78))
	_full(dim)
	_settings_panel.add_child(dim)
	var box := UI.panel()
	_anchor(box, 0.5, 0.5, -260, -210, 520, 420)
	_settings_panel.add_child(box)

	var title := UI.label(Globals.t("settings_title"), 26, UI.ACCENT)
	title.position = Vector2(24, 18)
	box.add_child(title)

	var sens_lbl := UI.label("", 16)
	sens_lbl.position = Vector2(24, 74)
	box.add_child(sens_lbl)
	var sens_sl := HSlider.new()
	sens_sl.min_value = 0.3
	sens_sl.max_value = 2.5
	sens_sl.step = 0.05
	sens_sl.value = Globals.sensitivity
	sens_sl.position = Vector2(24, 102)
	sens_sl.size = Vector2(472, 24)
	sens_sl.value_changed.connect(func(val: float):
		Globals.sensitivity = val
		Globals.save_settings()
		_refresh_settings_ui()
	)
	box.add_child(sens_sl)

	var vol_lbl := UI.label("", 16)
	vol_lbl.position = Vector2(24, 144)
	box.add_child(vol_lbl)
	var vol_sl := HSlider.new()
	vol_sl.min_value = 0.0
	vol_sl.max_value = 1.0
	vol_sl.step = 0.05
	vol_sl.value = Globals.master_volume
	vol_sl.position = Vector2(24, 172)
	vol_sl.size = Vector2(472, 24)
	vol_sl.value_changed.connect(func(val: float):
		Globals.master_volume = val
		Globals.apply_volume()
		Globals.save_settings()
		_refresh_settings_ui()
	)
	box.add_child(vol_sl)

	var sub_btn := UI.button("", 16)
	sub_btn.position = Vector2(24, 224)
	sub_btn.custom_minimum_size = Vector2(472, 42)
	sub_btn.size = Vector2(472, 42)
	sub_btn.pressed.connect(func():
		Globals.subtitles = not Globals.subtitles
		Globals.save_settings()
		_refresh_settings_ui()
	)
	box.add_child(sub_btn)

	var qual_btn := UI.button("", 16)
	qual_btn.position = Vector2(24, 280)
	qual_btn.custom_minimum_size = Vector2(472, 42)
	qual_btn.size = Vector2(472, 42)
	qual_btn.pressed.connect(func():
		Globals.graphics_quality = "fast" if Globals.graphics_quality == "high" else "high"
		Globals.save_settings()
		_refresh_settings_ui()
	)
	box.add_child(qual_btn)

	var back := UI.button(Globals.t("btn_back"))
	back.position = Vector2(24, 350)
	back.custom_minimum_size = Vector2(200, 44)
	back.pressed.connect(_on_settings_back_pressed)
	box.add_child(back)

	_settings_panel.set_meta("title", title)
	_settings_panel.set_meta("sens_lbl", sens_lbl)
	_settings_panel.set_meta("sens_sl", sens_sl)
	_settings_panel.set_meta("vol_lbl", vol_lbl)
	_settings_panel.set_meta("vol_sl", vol_sl)
	_settings_panel.set_meta("sub_btn", sub_btn)
	_settings_panel.set_meta("qual_btn", qual_btn)
	_settings_panel.set_meta("back", back)


func _refresh_settings_ui() -> void:
	if _settings_panel == null:
		return
	(_settings_panel.get_meta("title") as Label).text = Globals.t("settings_title")
	(_settings_panel.get_meta("sens_lbl") as Label).text = "%s: %.2fx" % [Globals.t("lbl_sens"), Globals.sensitivity]
	(_settings_panel.get_meta("vol_lbl") as Label).text = "%s: %d%%" % [Globals.t("lbl_vol"), int(round(Globals.master_volume * 100.0))]
	var sub_state := Globals.t("on_text") if Globals.subtitles else Globals.t("off_text")
	(_settings_panel.get_meta("sub_btn") as Button).text = "%s: %s" % [Globals.t("lbl_subtitles"), sub_state]
	var q_state := Globals.t("quality_high") if Globals.graphics_quality == "high" else Globals.t("quality_fast")
	(_settings_panel.get_meta("qual_btn") as Button).text = "%s: %s" % [Globals.t("lbl_quality"), q_state]
	(_settings_panel.get_meta("back") as Button).text = Globals.t("btn_back")


func _build_pause() -> void:
	_pause = Control.new()
	_full(_pause)
	_root.add_child(_pause)
	_menu_bg(_pause)
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(360, 0)
	center.add_child(v)
	_lbl_pause = UI.label(Globals.t("paused"), 46, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_lbl_pause)
	_btn_resume = UI.button(Globals.t("btn_resume"))
	_btn_resume.pressed.connect(_on_resume_pressed)
	v.add_child(_btn_resume)
	_btn_pause_settings = UI.button(Globals.t("btn_settings"))
	_btn_pause_settings.pressed.connect(_on_settings_pressed)
	v.add_child(_btn_pause_settings)
	_btn_restart = UI.button(Globals.t("btn_restart"))
	_btn_restart.pressed.connect(_on_restart_pressed)
	v.add_child(_btn_restart)
	_btn_menu = UI.button(Globals.t("btn_menu"))
	_btn_menu.pressed.connect(_on_menu_pressed)
	v.add_child(_btn_menu)
	_btn_lang_pause = UI.button("", 16)
	_btn_lang_pause.pressed.connect(_on_lang_pressed)
	v.add_child(_btn_lang_pause)
	var tip := UI.label(Globals.t("controls_kb"), 12, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(400, 0)
	v.add_child(tip)
	_pause.set_meta("tip", tip)


func _build_over() -> void:
	_over = Control.new()
	_full(_over)
	_root.add_child(_over)
	var bg := UI.fill_rect(Color(0.12, 0.02, 0.02, 0.93))
	_full(bg)
	_over.add_child(bg)
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	v.custom_minimum_size = Vector2(420, 0)
	center.add_child(v)
	_lbl_over = UI.label(Globals.t("gameover"), 30, Color(0.95, 0.5, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	_lbl_over.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_lbl_over)
	_btn_retry = UI.button(Globals.t("btn_restart"))
	_btn_retry.pressed.connect(_on_restart_pressed)
	v.add_child(_btn_retry)
	_btn_over_menu = UI.button(Globals.t("btn_menu"))
	_btn_over_menu.pressed.connect(_on_menu_pressed)
	v.add_child(_btn_over_menu)


func _build_win() -> void:
	_win = Control.new()
	_full(_win)
	_root.add_child(_win)
	var bg := UI.fill_rect(Color(0.03, 0.07, 0.06, 0.94))
	_full(bg)
	_win.add_child(bg)
	var center := CenterContainer.new()
	_full(center)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(520, 0)
	center.add_child(v)
	_lbl_win = UI.label(Globals.t("victory"), 52, UI.OK, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_lbl_win)
	_lbl_stats = UI.label("", 20, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_lbl_stats)
	_btn_win_menu = UI.button(Globals.t("btn_menu"))
	_btn_win_menu.pressed.connect(_on_menu_pressed)
	v.add_child(_btn_win_menu)


func _build_intro() -> void:
	_intro = Control.new()
	_full(_intro)
	_root.add_child(_intro)
	var bg := UI.fill_rect(Color(0, 0, 0, 0.9))
	_full(bg)
	_intro.add_child(bg)
	_intro_label = UI.label("", 28, Color(0.95, 0.92, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
	_anchor(_intro_label, 0.5, 0.5, -450, -110, 900, 220)
	_intro_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_intro.add_child(_intro_label)


# ------------------------------------------------------------------- screens

func show_menu() -> void:
	_visible_only(_menu)
	_hud.visible = false


func show_game() -> void:
	_settings_panel.visible = false
	_visible_only(_hud)


func show_pause() -> void:
	_visible_only(_hud, _pause)


func show_over() -> void:
	_settings_panel.visible = false
	_visible_only(_over)


func show_win(stats: Dictionary) -> void:
	_settings_panel.visible = false
	_lbl_stats.text = "%s  %s\n%s  %s\n%s  %s" % [
		Globals.t("time_label"), Globals.format_time(float(stats.get("time", 0.0))),
		Globals.t("kills"), str(stats.get("kills", 0)),
		Globals.t("accuracy"), "%d%%" % int(stats.get("accuracy", 0.0)),
	]
	_visible_only(_win)


func show_intro(text: String) -> void:
	_visible_only(_intro)
	_intro_label.text = text


func _visible_only(a: Control, b: Control = null, c: Control = null) -> void:
	_hud.visible = a == _hud
	_menu.visible = a == _menu
	_pause.visible = a == _pause
	_over.visible = a == _over
	_win.visible = a == _win
	_intro.visible = a == _intro
	if b != null:
		b.visible = true
	if c != null:
		c.visible = true


func _toggle_models() -> void:
	Globals.use_external_models = not Globals.use_external_models
	Globals.save_settings()
	models_toggled.emit()
	_apply_language()


func _apply_language() -> void:
	_lbl_title.text = Globals.t("game_title")
	_lbl_menu_sub.text = Globals.t("game_subtitle")
	_lbl_tagline.text = Globals.t("tagline")
	_btn_start.text = Globals.t("btn_start")
	_btn_controls.text = Globals.t("btn_howto")
	_btn_settings.text = Globals.t("btn_settings")
	_btn_quit.text = Globals.t("btn_quit")
	_lbl_controls.text = Globals.t("menu_tip")
	_btn_lang.text = Globals.t("btn_lang")
	_btn_lang_pause.text = Globals.t("btn_lang")
	_btn_models.text = Globals.t("models_on") if Globals.use_external_models else Globals.t("models_off")
	_lbl_pause.text = Globals.t("paused")
	_btn_resume.text = Globals.t("btn_resume")
	_btn_pause_settings.text = Globals.t("btn_settings")
	_btn_restart.text = Globals.t("btn_restart")
	_btn_menu.text = Globals.t("btn_menu")
	_btn_retry.text = Globals.t("btn_restart")
	_btn_over_menu.text = Globals.t("btn_menu")
	_btn_win_menu.text = Globals.t("btn_menu")
	_lbl_over.text = Globals.t("gameover")
	_lbl_win.text = Globals.t("victory")
	var kb := _ctrl_panel.get_meta("kb") as Label
	var tc := _ctrl_panel.get_meta("tc") as Label
	var tt := _ctrl_panel.get_meta("title") as Label
	var bk := _ctrl_panel.get_meta("back") as Button
	if kb != null:
		kb.text = Globals.t("controls_kb") + "  •  1-4 / Scroll " + Globals.t("weapon_hint")
	if tc != null:
		tc.text = Globals.t("controls_touch")
	if tt != null:
		tt.text = Globals.t("btn_howto")
	if bk != null:
		bk.text = Globals.t("btn_back")
	var tip := _pause.get_meta("tip") as Label
	if tip != null:
		tip.text = Globals.t("controls_kb")
	_boss_label.text = Globals.t("boss_name")
	if _clue_count >= 0:
		_lbl_clues.text = Globals.t("clue_fmt", [_clue_count])
	if player != null:
		_on_health(player.health, player.armor)
		_on_ammo(player.mag, player.reserve)
		_on_weapon_changed(player.current_weapon, player.mag, player.reserve, player.unlocked_weapons)
	_refresh_alive()
	_refresh_settings_ui()
	_set_prompt_text(_lbl_prompt.text)


# -------------------------------------------------------------------- binding

func bind_player(p: Player) -> void:
	player = p
	p.health_changed.connect(_on_health)
	p.ammo_changed.connect(_on_ammo)
	p.reload_changed.connect(_on_reload)
	p.weapon_changed.connect(_on_weapon_changed)
	p.weapon_unlocked.connect(_on_weapon_unlocked)
	p.prompt_changed.connect(_set_prompt_text)
	p.hit_confirmed.connect(func(head: bool): crosshair.mark_hit(head))
	p.hit_damage.connect(_on_hit_damage)
	p.damaged.connect(flash_damage)
	radar.player = p
	p.is_touch = _touch_ui
	if _look_pad != null:
		_look_pad.target = p
	_on_health(p.health, p.armor)
	_on_ammo(p.mag, p.reserve)
	_on_weapon_changed(p.current_weapon, p.mag, p.reserve, p.unlocked_weapons)
	_lbl_status.text = ""


func set_world_objects(enemies: Array, clues: Array) -> void:
	radar.enemies = enemies
	radar.clues = clues
	_update_alive_from(enemies)


func set_alive_count(alive_n: int, kills_n: int) -> void:
	_alive_count = alive_n
	_kills_count = kills_n
	_refresh_alive()


func _update_alive_from(enemies: Array) -> void:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and not bool(e.get("dead")):
			n += 1
	_alive_count = n
	_refresh_alive()


func _refresh_alive() -> void:
	if _lbl_alive == null:
		return
	if Globals.lang == "bn":
		_lbl_alive.text = "শত্রু %d   |   নিহত %d" % [_alive_count, _kills_count]
	else:
		_lbl_alive.text = "ALIVE %d   |   KILLS %d" % [_alive_count, _kills_count]


func set_map_data(rects: Array, roads: Array) -> void:
	radar.building_rects = rects
	radar.road_lines = roads


func set_objective(text: String, target: Vector3, has_target: bool) -> void:
	_lbl_objective.text = text
	_target = target
	_has_target = has_target
	radar.target = target
	radar.has_target = has_target
	compass.has_target = has_target
	if not has_target:
		_lbl_compass_dist.text = ""


func set_clues(n: int) -> void:
	_clue_count = n
	_lbl_clues.text = Globals.t("clue_fmt", [n])


func set_boss(frac: float) -> void:
	_boss_panel.visible = true
	_boss_fill.size.x = 420.0 * clampf(frac, 0.0, 1.0)


func hide_boss() -> void:
	_boss_panel.visible = false


func show_subtitle(text: String, seconds: float = 4.0) -> void:
	if not Globals.subtitles:
		_lbl_subtitle.text = ""
		_sub_t = 0.0
		return
	_lbl_subtitle.text = text
	_sub_t = seconds


func show_kill(total_kills: int) -> void:
	_kills_count = total_kills
	_update_alive_from(radar.enemies)
	_lbl_kill.text = "%s (×%d)" % [Globals.t("kill_msg"), total_kills]
	_lbl_kill.modulate.a = 1.0
	_kill_t = 2.2


func _on_hit_damage(amount: float, headshot: bool) -> void:
	var dmg := int(round(amount))
	if headshot:
		_lbl_hit.text = Globals.t("headshot_msg", [dmg])
		_lbl_hit.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	else:
		_lbl_hit.text = Globals.t("hit_msg", [dmg])
		_lbl_hit.add_theme_color_override("font_color", Color(0.98, 0.98, 0.94))
	_lbl_hit.modulate.a = 1.0
	_hit_t = 0.75


func _on_weapon_changed(kind: String, mag: int, reserve: int, unlocked: Array) -> void:
	_lbl_weapon.text = Weapons.display_name(kind, Globals.lang)
	if _weapon_icon != null:
		_weapon_icon.kind = kind
	_on_ammo(mag, reserve)
	var parts: Array[String] = []
	for i in Weapons.ORDER.size():
		var w: String = Weapons.ORDER[i]
		if w in unlocked:
			var sh := str(Weapons.get_spec(w).get("short", w.to_upper()))
			if w == kind:
				parts.append("[%d:%s]" % [i + 1, sh])
			else:
				parts.append("%d:%s" % [i + 1, sh])
	_lbl_slots.text = "  ".join(parts)


func _on_weapon_unlocked(kind: String) -> void:
	show_subtitle(Globals.t("weapon_unlock", [Weapons.display_name(kind, Globals.lang)]), 3.8)


func _set_prompt_text(text: String) -> void:
	_lbl_prompt.text = text


func flash_damage(_amount: float) -> void:
	_vignette.color.a = 0.42
	var tw := create_tween()
	tw.tween_property(_vignette, "color:a", 0.0, 0.55)


func _on_health(hp: float, armor: float) -> void:
	_hp_fill.size.x = 350.0 * clampf(hp / 100.0, 0.0, 1.0)
	_armor_fill.size.x = 350.0 * clampf(armor / 100.0, 0.0, 1.0)
	_lbl_hp.text = "HP %d / 100" % int(ceil(hp))
	_lbl_armor.text = "%s %d" % [Globals.t("armor"), int(ceil(armor))]


func _on_ammo(mag: int, reserve: int) -> void:
	_lbl_ammo.text = "%d / %d" % [mag, reserve]
	if mag == 0:
		_lbl_status.text = Globals.t("no_ammo")
	elif player != null and not player.reloading:
		_lbl_status.text = ""


func _on_reload(active: bool, duration: float) -> void:
	if _reload_tw != null and _reload_tw.is_valid():
		_reload_tw.kill()
		_reload_tw = null
	if active:
		_lbl_status.text = Globals.t("reloading")
		_reload_tw = create_tween()
		_reload_tw.tween_interval(duration)
		_reload_tw.tween_callback(func():
			if player != null and not player.reloading and player.mag > 0:
				_lbl_status.text = ""
		)
	else:
		_lbl_status.text = ""


func _on_stick(v: Vector2) -> void:
	if player != null:
		player.is_touch = _touch_ui
		player.set_touch_vector(v)


# ------------------------------------------------------------------ per-frame

func _process(delta: float) -> void:
	if player != null and _hud.visible:
		crosshair.spread = player.current_spread()
		crosshair.aiming = player.aiming
		var yaw := player.rotation.y
		crosshair.queue_redraw()
		compass.yaw = yaw
		if _has_target:
			var d := _target - player.global_position
			var dist := Vector2(d.x, d.z).length()
			_lbl_compass_dist.text = Globals.t("dist", [int(dist)])
			compass.target_bearing = fposmod(rad_to_deg(atan2(d.x, -d.z)), 360.0)
		compass.queue_redraw()
	if _sub_t > 0.0:
		_sub_t -= delta
		if _sub_t <= 0.0:
			_lbl_subtitle.text = ""
	if _hit_t > 0.0:
		_hit_t -= delta
		_lbl_hit.modulate.a = clampf(_hit_t / 0.75, 0.0, 1.0)
		if _hit_t <= 0.0:
			_lbl_hit.text = ""
	if _kill_t > 0.0:
		_kill_t -= delta
		_lbl_kill.modulate.a = clampf(_kill_t / 0.7, 0.0, 1.0)
		if _kill_t <= 0.0:
			_lbl_kill.text = ""
