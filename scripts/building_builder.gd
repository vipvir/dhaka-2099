class_name BuildingBuilder
extends RefCounted
## Builds realistic Dhaka / GTA-style architectural buildings using real CC0 PBR
## facade, brick, concrete and glass materials with balconies, parapets, AC units and water tanks.


static func build_tower(world: Node3D, pos: Vector3, width: float, depth: float, height: float,
		yaw: float, facade_kind: String, rng: RandomNumberGenerator) -> Rect2:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	world.add_child(root)

	var conc := PBR.concrete_mat(Color(0.46, 0.45, 0.43), 0.25)
	var conc_dark := PBR.concrete_mat(Color(0.26, 0.26, 0.27), 0.25)
	var metal := PBR.metal_mat(Color(0.14, 0.15, 0.17), 0.4, 0.8)
	var fac := PBR.facade_mat(facade_kind, 0.085, Color(0.55, 0.56, 0.60))

	var podium_h := 3.8
	# Ground floor podium + entrance canopy
	_mesh(root, Vector3(width, podium_h, depth), Vector3(0, podium_h * 0.5, 0), conc_dark)
	_mesh(root, Vector3(width * 0.52, 0.28, 1.8), Vector3(0, podium_h - 0.1, depth * 0.5 + 0.85), metal)
	_mesh(root, Vector3(width * 0.42, 2.8, 0.16), Vector3(0, 1.4, depth * 0.5 + 0.02),
		PBR.metal_mat(Color(0.05, 0.07, 0.10), 0.08, 0.5))

	# Main tower shaft with photographic facade + corner concrete pilasters
	var shaft_h := height - podium_h
	var sw := width - 0.5
	var sd := depth - 0.5
	_mesh(root, Vector3(sw, shaft_h, sd), Vector3(0, podium_h + shaft_h * 0.5, 0), fac)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_mesh(root, Vector3(0.65, shaft_h + 0.4, 0.65),
				Vector3(sx * sw * 0.5, podium_h + shaft_h * 0.5, sz * sd * 0.5), conc)

	# Horizontal concrete cornice bands every ~7m
	var band_y := podium_h + 6.5
	while band_y < height - 1.5:
		_mesh(root, Vector3(sw + 0.35, 0.32, sd + 0.35), Vector3(0, band_y, 0), conc)
		band_y += 6.8

	# Concrete roof slab + parapet + rooftop penthouse & HVAC
	_mesh(root, Vector3(sw + 0.4, 0.45, sd + 0.4), Vector3(0, height + 0.1, 0), conc_dark)
	_parapet(root, sw + 0.4, sd + 0.4, height + 0.32, 0.75, conc)
	_mesh(root, Vector3(sw * 0.45, 2.4, sd * 0.45), Vector3(rng.randf_range(-1.0, 1.0), height + 1.3, 0), conc_dark)
	_mesh(root, Vector3(1.6, 1.1, 1.4), Vector3(-sw * 0.25, height + 0.85, sd * 0.2), metal)

	if height > 22.0:
		var ant := _mesh(root, Vector3(0.14, 4.2, 0.14), Vector3(0, height + 3.4, 0), metal)
		ant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_emissive(root, Vector3(0.28, 0.28, 0.28), Vector3(0, height + 5.6, 0), Color(1.0, 0.18, 0.12), 2.5)

	_add_box_collider(root, Vector3(width, height + 0.6, depth), Vector3(0, (height + 0.6) * 0.5, 0))
	return _world_rect(pos, width, depth, yaw)


static func build_apartment(world: Node3D, pos: Vector3, width: float, depth: float, height: float,
		yaw: float, facade_kind: String, rng: RandomNumberGenerator) -> Rect2:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	world.add_child(root)

	var brick := PBR.brick_mat(Color(0.66, 0.56, 0.48), 0.32)
	var conc := PBR.concrete_mat(Color(0.50, 0.49, 0.46), 0.25)
	var conc_dark := PBR.concrete_mat(Color(0.32, 0.31, 0.29), 0.25)
	var metal := PBR.metal_mat(Color(0.16, 0.17, 0.18), 0.48, 0.75)
	var fac := PBR.facade_mat(facade_kind, 0.095, Color(0.56, 0.54, 0.52))

	var base_h := 3.3
	# Ground floor brick shopfront with metal shutters
	_mesh(root, Vector3(width, base_h, depth), Vector3(0, base_h * 0.5, 0), brick)
	_mesh(root, Vector3(width * 0.36, 2.3, 0.12), Vector3(-width * 0.24, 1.2, depth * 0.5 + 0.04), metal)
	_mesh(root, Vector3(width * 0.36, 2.3, 0.12), Vector3(width * 0.24, 1.2, depth * 0.5 + 0.04), metal)
	_mesh(root, Vector3(width + 0.4, 0.22, 1.1), Vector3(0, base_h - 0.1, depth * 0.5 + 0.45), conc_dark)

	# Upper residential floors
	var upper_h := height - base_h
	_mesh(root, Vector3(width - 0.2, upper_h, depth - 0.2), Vector3(0, base_h + upper_h * 0.5, 0), fac)

	# Concrete balconies & exterior AC condenser units on front/back
	var floors := int(upper_h / 3.4)
	for f in floors:
		var fy := base_h + 0.3 + float(f) * 3.4
		_mesh(root, Vector3(width * 0.44, 0.22, 1.05), Vector3(-width * 0.22, fy, depth * 0.5 + 0.42), conc)
		_mesh(root, Vector3(width * 0.44, 0.75, 0.08), Vector3(-width * 0.22, fy + 0.45, depth * 0.5 + 0.90), metal)
		if f > 0 and rng.randf() < 0.75:
			_mesh(root, Vector3(0.75, 0.52, 0.38), Vector3(width * 0.28, fy + 1.2, depth * 0.5 + 0.16),
				PBR.concrete_mat(Color(0.68, 0.68, 0.66), 0.5))

	# Parapet, vines, clothesline & iconic Bangladesh-flag rooftop water tank
	_mesh(root, Vector3(width + 0.2, 0.38, depth + 0.2), Vector3(0, height + 0.1, 0), conc_dark)
	_parapet(root, width + 0.2, depth + 0.2, height + 0.28, 0.85, brick)
	_add_vines(root, Vector3(0, height + 0.65, depth * 0.5 + 0.12), width * 0.65)
	_water_tank(root, Vector3(width * 0.22, height + 0.3, -depth * 0.18), metal, rng.randf() < 0.55)
	if rng.randf() < 0.65:
		_clothesline(root, Vector3(-width * 0.2, height + 0.3, 0.0), width * 0.45, metal)

	_add_box_collider(root, Vector3(width, height + 0.5, depth), Vector3(0, (height + 0.5) * 0.5, 0))
	return _world_rect(pos, width, depth, yaw)


static func build_market_stall(world: Node3D, pos: Vector3, yaw: float, label_text: String = "") -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	world.add_child(root)

	var brick := PBR.brick_mat(Color(0.62, 0.50, 0.42), 0.38)
	var conc := PBR.concrete_mat(Color(0.38, 0.36, 0.33), 0.3)
	var metal := PBR.metal_mat(Color(0.18, 0.22, 0.25), 0.55, 0.7)

	_mesh(root, Vector3(6.2, 3.2, 4.2), Vector3(0, 1.6, 0), brick)
	_mesh(root, Vector3(6.6, 0.24, 5.4), Vector3(0, 3.3, 0.4), metal)
	_mesh(root, Vector3(4.6, 2.2, 0.12), Vector3(0, 1.15, 2.1), metal)
	_mesh(root, Vector3(6.2, 0.65, 0.18), Vector3(0, 2.85, 2.2), conc)
	if not label_text.is_empty():
		var lbl := Label3D.new()
		lbl.text = label_text
		lbl.font = UI.font()
		lbl.font_size = 56
		lbl.pixel_size = 0.008
		lbl.position = Vector3(0, 2.85, 2.32)
		lbl.modulate = Color(1.0, 0.82, 0.35)
		root.add_child(lbl)
	_add_box_collider(root, Vector3(6.2, 3.4, 4.2), Vector3(0, 1.7, 0))


static func build_hospital(world: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	world.add_child(root)

	var conc := PBR.concrete_mat(Color(0.62, 0.61, 0.58), 0.22)
	var conc_dark := PBR.concrete_mat(Color(0.32, 0.33, 0.35), 0.25)
	var fac := PBR.facade_mat("facade_office", 0.085, Color(0.56, 0.58, 0.60))
	var metal := PBR.metal_mat(Color(0.15, 0.16, 0.18), 0.4, 0.8)

	# Main wing + ground ambulance porch
	_mesh(root, Vector3(13.0, 3.8, 9.8), Vector3(0, 1.9, 0), conc)
	_mesh(root, Vector3(12.6, 10.8, 9.4), Vector3(0, 3.8 + 5.4, 0), fac)
	_mesh(root, Vector3(13.2, 0.45, 10.0), Vector3(0, 14.8, 0), conc_dark)
	_parapet(root, 13.2, 10.0, 15.0, 0.8, conc)

	# Front ambulance canopy with concrete pillars
	_mesh(root, Vector3(6.4, 0.38, 4.2), Vector3(0, 3.6, 6.8), conc)
	_mesh(root, Vector3(0.45, 3.5, 0.45), Vector3(-2.7, 1.75, 8.4), conc_dark)
	_mesh(root, Vector3(0.45, 3.5, 0.45), Vector3(2.7, 1.75, 8.4), conc_dark)

	# Glowing red medical cross on rooftop
	_emissive(root, Vector3(2.8, 0.75, 0.45), Vector3(0, 16.5, 4.8), Color(0.95, 0.14, 0.14), 2.2)
	_emissive(root, Vector3(0.75, 2.8, 0.45), Vector3(0, 16.5, 4.8), Color(0.95, 0.14, 0.14), 2.2)

	_add_box_collider(root, Vector3(13.0, 15.4, 9.8), Vector3(0, 7.7, 0))


static func _parapet(root: Node3D, w: float, d: float, y: float, h: float, mat: Material) -> void:
	_mesh(root, Vector3(w, h, 0.28), Vector3(0, y + h * 0.5, d * 0.5 - 0.14), mat)
	_mesh(root, Vector3(w, h, 0.28), Vector3(0, y + h * 0.5, -d * 0.5 + 0.14), mat)
	_mesh(root, Vector3(0.28, h, d), Vector3(w * 0.5 - 0.14, y + h * 0.5, 0), mat)
	_mesh(root, Vector3(0.28, h, d), Vector3(-w * 0.5 + 0.14, y + h * 0.5, 0), mat)


static func _water_tank(root: Node3D, pos: Vector3, leg_mat: Material, flag_style: bool = false) -> void:
	for sx in [-0.48, 0.48]:
		for sz in [-0.48, 0.48]:
			_mesh(root, Vector3(0.11, 1.3, 0.11), pos + Vector3(sx, 0.65, sz), leg_mat)
	var tank := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.72
	cm.bottom_radius = 0.72
	cm.height = 1.5
	cm.radial_segments = 14
	tank.mesh = cm
	if flag_style:
		tank.material_override = PBR.flag_tank_mat()
	else:
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(0.08, 0.18, 0.28)
		tmat.roughness = 0.45
		tank.material_override = tmat
	tank.position = pos + Vector3(0, 2.0, 0)
	root.add_child(tank)


static func _add_vines(root: Node3D, pos: Vector3, span: float) -> void:
	var vine_mat := PBR.leaf_mat(Color(0.22, 0.48, 0.15))
	for i in 5:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(span * 0.26, 0.9)
		q.mesh = qm
		q.material_override = vine_mat
		q.position = pos + Vector3(lerpf(-span * 0.38, span * 0.38, float(i) / 4.0), -0.25, 0.06)
		q.rotation_degrees = Vector3(12.0, 0.0, randf_range(-12.0, 12.0))
		root.add_child(q)


static func _clothesline(root: Node3D, pos: Vector3, span: float, pole_mat: Material) -> void:
	_mesh(root, Vector3(0.08, 1.3, 0.08), pos + Vector3(-span * 0.5, 0.65, 0), pole_mat)
	_mesh(root, Vector3(0.08, 1.3, 0.08), pos + Vector3(span * 0.5, 0.65, 0), pole_mat)
	_mesh(root, Vector3(span, 0.03, 0.03), pos + Vector3(0, 1.2, 0), pole_mat)
	var cols := [Color(0.85, 0.22, 0.22), Color(0.25, 0.55, 0.85), Color(0.92, 0.82, 0.25), Color(0.92, 0.90, 0.86)]
	for i in 4:
		var cm := StandardMaterial3D.new()
		cm.albedo_color = cols[i]
		cm.roughness = 0.9
		_mesh(root, Vector3(0.45, 0.58, 0.05), pos + Vector3(lerpf(-span * 0.35, span * 0.35, float(i) / 3.0), 0.88, 0), cm)


static func build_dhaka_signboard(world: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	world.add_child(root)
	var metal := PBR.metal_mat(Color(0.18, 0.19, 0.20), 0.5, 0.8)
	_mesh(root, Vector3(0.18, 2.2, 0.18), Vector3(-2.6, 1.1, 0), metal)
	_mesh(root, Vector3(0.18, 2.2, 0.18), Vector3(2.6, 1.1, 0), metal)
	var board_mat := StandardMaterial3D.new()
	board_mat.albedo_color = Color(0.08, 0.34, 0.22)
	board_mat.roughness = 0.72
	_mesh(root, Vector3(6.8, 2.6, 0.22), Vector3(0, 2.4, 0), board_mat)
	var lbl := Label3D.new()
	lbl.text = "ঢাকা"
	lbl.font = UI.font()
	lbl.font_size = 132
	lbl.pixel_size = 0.011
	lbl.position = Vector3(0, 2.4, 0.15)
	lbl.modulate = Color(0.98, 0.96, 0.90)
	lbl.outline_size = 14
	lbl.outline_modulate = Color(0.04, 0.14, 0.08)
	root.add_child(lbl)
	var lbl_back := lbl.duplicate() as Label3D
	lbl_back.position = Vector3(0, 2.4, -0.15)
	lbl_back.rotation.y = PI
	root.add_child(lbl_back)


static func build_flag_tower(world: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	world.add_child(root)
	var rust := PBR.metal_mat(Color(0.28, 0.18, 0.14), 0.75, 0.45)
	for sx in [-1.1, 1.1]:
		for sz in [-1.1, 1.1]:
			_mesh(root, Vector3(0.18, 6.2, 0.18), Vector3(sx, 3.1, sz), rust)
	_mesh(root, Vector3(2.8, 0.22, 2.8), Vector3(0, 6.2, 0), rust)
	var tank := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.25
	cm.bottom_radius = 1.25
	cm.height = 2.6
	cm.radial_segments = 16
	tank.mesh = cm
	tank.material_override = PBR.flag_tank_mat()
	tank.position = Vector3(0, 7.6, 0)
	root.add_child(tank)
	_add_vines(root, Vector3(0, 6.4, 1.4), 2.4)
	_add_box_collider(root, Vector3(2.6, 8.8, 2.6), Vector3(0, 4.4, 0))


static func build_mosque(world: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	world.add_child(root)
	var wall := PBR.concrete_mat(Color(0.76, 0.75, 0.72), 0.25)
	var trim := PBR.concrete_mat(Color(0.26, 0.42, 0.36), 0.3)
	var gold := PBR.metal_mat(Color(0.88, 0.72, 0.24), 0.25, 0.85)
	_mesh(root, Vector3(13.0, 9.0, 12.0), Vector3(0, 4.5, 0), wall)
	_mesh(root, Vector3(13.4, 0.6, 12.4), Vector3(0, 9.2, 0), trim)
	# Main dome
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 3.8
	sm.height = 5.4
	dome.mesh = sm
	dome.material_override = wall
	dome.position = Vector3(0, 9.5, 0)
	root.add_child(dome)
	_mesh(root, Vector3(0.18, 2.2, 0.18), Vector3(0, 13.0, 0), gold)
	# Slender minaret
	_mesh(root, Vector3(2.4, 28.0, 2.4), Vector3(-6.2, 14.0, 4.5), wall)
	_mesh(root, Vector3(3.1, 0.6, 3.1), Vector3(-6.2, 21.5, 4.5), trim)
	_mesh(root, Vector3(3.1, 0.6, 3.1), Vector3(-6.2, 27.6, 4.5), trim)
	var top_d := MeshInstance3D.new()
	var sm2 := SphereMesh.new()
	sm2.radius = 1.25
	sm2.height = 2.4
	top_d.mesh = sm2
	top_d.material_override = trim
	top_d.position = Vector3(-6.2, 28.8, 4.5)
	root.add_child(top_d)
	_mesh(root, Vector3(0.14, 2.4, 0.14), Vector3(-6.2, 30.8, 4.5), gold)
	_add_box_collider(root, Vector3(14.5, 12.0, 13.0), Vector3(0, 6.0, 0))


static func build_metro_viaduct(world: Node3D, x_pos: float, z_start: float, z_end: float) -> void:
	var root := Node3D.new()
	world.add_child(root)
	var conc := PBR.concrete_mat(Color(0.56, 0.55, 0.52), 0.2)
	var dark := PBR.concrete_mat(Color(0.32, 0.33, 0.34), 0.22)
	var length := absf(z_end - z_start)
	var mid_z := (z_start + z_end) * 0.5
	var deck_y := 10.6
	# Elevated deck + concrete side parapets
	_mesh(root, Vector3(7.4, 1.1, length), Vector3(x_pos, deck_y, mid_z), conc)
	_mesh(root, Vector3(0.45, 1.1, length), Vector3(x_pos - 3.5, deck_y + 0.9, mid_z), conc)
	_mesh(root, Vector3(0.45, 1.1, length), Vector3(x_pos + 3.5, deck_y + 0.9, mid_z), conc)
	# Pillars every 24m (placed cleanly along avenue median/curb)
	var pz := z_start + 12.0
	while pz < z_end:
		_mesh(root, Vector3(1.8, deck_y - 0.5, 1.8), Vector3(x_pos, (deck_y - 0.5) * 0.5, pz), dark)
		_mesh(root, Vector3(6.6, 1.1, 2.2), Vector3(x_pos, deck_y - 0.8, pz), conc)
		_add_box_collider(root, Vector3(2.0, deck_y, 2.0), Vector3(x_pos, deck_y * 0.5, pz))
		pz += 24.0
	# Sleek Dhaka Metro train parked on top
	var train_body := StandardMaterial3D.new()
	train_body.albedo_color = Color(0.86, 0.88, 0.90)
	train_body.roughness = 0.28
	var stripe := StandardMaterial3D.new()
	stripe.albedo_color = Color(0.08, 0.48, 0.26)
	var glass := PBR.metal_mat(Color(0.06, 0.08, 0.12), 0.08, 0.5)
	_mesh(root, Vector3(3.0, 2.8, 28.0), Vector3(x_pos, deck_y + 2.0, -24.0), train_body)
	_mesh(root, Vector3(3.06, 0.45, 28.05), Vector3(x_pos, deck_y + 1.2, -24.0), stripe)
	_mesh(root, Vector3(3.08, 0.95, 25.0), Vector3(x_pos, deck_y + 2.35, -24.0), glass)


static func build_river_and_bridge(world: Node3D) -> void:
	var root := Node3D.new()
	world.add_child(root)
	# Wide Buriganga/Hatirjheel river along East & North-East horizon
	var river := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(240.0, 560.0)
	river.mesh = pm
	river.material_override = PBR.water_mat()
	river.position = Vector3(248.0, -0.45, -40.0)
	root.add_child(river)

	# Concrete embankment
	var conc := PBR.concrete_mat(Color(0.45, 0.44, 0.42), 0.2)
	_mesh(root, Vector3(8.0, 2.2, 540.0), Vector3(132.0, 0.5, -40.0), conc)

	# Iconic Cable-Stayed Bridge spanning the river at z = -75
	var bz := -75.0
	_mesh(root, Vector3(220.0, 1.4, 10.0), Vector3(235.0, 12.0, bz), conc)
	var cable_mat := PBR.metal_mat(Color(0.65, 0.68, 0.72), 0.35, 0.8)
	for px_v in [188.0, 272.0]:
		var px := float(px_v)
		_mesh(root, Vector3(2.8, 38.0, 1.6), Vector3(px, 19.0, bz - 4.6), conc)
		_mesh(root, Vector3(2.8, 38.0, 1.6), Vector3(px, 19.0, bz + 4.6), conc)
		_mesh(root, Vector3(2.8, 2.2, 10.8), Vector3(px, 34.0, bz), conc)
		for side_v in [-1.0, 1.0]:
			var side := float(side_v)
			for k in range(1, 6):
				var anchor_x: float = px + side * float(k) * 7.5
				var top_p := Vector3(px, 35.0 - float(k) * 1.4, bz)
				var deck_p := Vector3(anchor_x, 12.5, bz)
				var diff := deck_p - top_p
				var c := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.14, 0.14, diff.length())
				c.mesh = bm
				c.material_override = cable_mat
				root.add_child(c)
				c.global_position = (top_p + deck_p) * 0.5
				c.look_at(deck_p, Vector3.UP)


static func build_dhaka_bus(world: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	world.add_child(root)
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.08, 0.38, 0.22)
	green.roughness = 0.42
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.76, 0.14, 0.14)
	red.roughness = 0.42
	var glass := PBR.metal_mat(Color(0.05, 0.07, 0.10), 0.08, 0.55)
	var tire := PBR.metal_mat(Color(0.08, 0.08, 0.08), 0.85, 0.05)

	_mesh(root, Vector3(2.45, 2.2, 7.6), Vector3(0, 1.45, 0), green)
	_mesh(root, Vector3(2.50, 0.55, 7.65), Vector3(0, 1.05, 0), red)
	_mesh(root, Vector3(2.52, 0.78, 6.8), Vector3(0, 2.0, 0), glass)
	_mesh(root, Vector3(2.2, 0.22, 7.2), Vector3(0, 2.65, 0), PBR.concrete_mat(Color(0.45, 0.45, 0.45), 0.4))
	for sx in [-1.15, 1.15]:
		for sz in [-2.3, 2.2]:
			var w := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.46
			cm.bottom_radius = 0.46
			cm.height = 0.28
			cm.radial_segments = 12
			w.mesh = cm
			w.rotation_degrees.z = 90.0
			w.material_override = tire
			w.position = Vector3(sx, 0.46, sz)
			root.add_child(w)
	_add_box_collider(root, Vector3(2.5, 2.8, 7.6), Vector3(0, 1.4, 0))


static func _mesh(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _emissive(parent: Node3D, size: Vector3, pos: Vector3, col: Color, energy: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	_mesh(parent, size, pos, m)


static func _add_box_collider(root: Node3D, size: Vector3, center: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Globals.LAYER_WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = center
	body.add_child(cs)
	root.add_child(body)


static func _world_rect(pos: Vector3, w: float, d: float, yaw: float) -> Rect2:
	var rw := w if absf(cos(yaw)) > 0.5 else d
	var rd := d if absf(cos(yaw)) > 0.5 else w
	return Rect2(pos.x - rw * 0.5, pos.z - rd * 0.5, rw, rd)
