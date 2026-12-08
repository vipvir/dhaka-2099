class_name WorldBuilder
extends RefCounted
## Builds the Dhaka 2099 3D city using CC0 Quaternius buildings, modular streets,
## vehicles, trees, landmarks, distant skyline, pickups, Don's compound and Eva's cage.

const MAP := 260.0
const BLOCK := 36.0
const GRID_LINES := [-72.0, -36.0, 0.0, 36.0, 72.0]
const BLOCK_CENTERS := [-90.0, -54.0, -18.0, 18.0, 54.0, 90.0]

const AREA1 := Vector3(-54.0, 0.0, 54.0)
const AREA2 := Vector3(54.0, 0.0, 18.0)
const AREA3 := Vector3(-54.0, 0.0, -54.0)
const HQ := Vector3(0.0, 0.0, -90.0)
const SPAWN := Vector3(0.0, 0.0, 102.0)

const CONCRETE := [
	Color(0.30, 0.29, 0.27), Color(0.24, 0.24, 0.23), Color(0.34, 0.31, 0.27),
	Color(0.20, 0.21, 0.20), Color(0.36, 0.24, 0.19), Color(0.27, 0.26, 0.24),
]

const FACADES_TOWER := ["facade_glass1", "facade_glass2", "facade_tower", "facade_office"]
const FACADES_APT := ["facade_apt1", "facade_apt2", "facade_office"]

const VEHICLES := [
	"res://assets/models/vehicles/Taxi.fbx",
	"res://assets/models/vehicles/NormalCar1.fbx",
	"res://assets/models/vehicles/NormalCar2.fbx",
	"res://assets/models/vehicles/SUV.fbx",
	"res://assets/models/vehicles/SportsCar.fbx",
	"res://assets/models/vehicles/SportsCar2.fbx",
	"res://assets/models/vehicles/Cop.fbx",
	"res://assets/models/vehicles/Cop_SUV.fbx",
]

const TREES := [
	"res://assets/models/nature/Tree1.fbx",
	"res://assets/models/nature/Tree2.fbx",
	"res://assets/models/nature/Tree3.fbx",
	"res://assets/models/nature/Tree4.fbx",
]

static var _scene_cache: Dictionary = {}
static var _aabb_cache: Dictionary = {}


static func build(world: Node3D) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20990101
	_environment(world)
	_ground(world)
	_streets(world, rng)
	_boundary_and_skyline(world, rng)

	var building_rects: Array = _city_blocks(world, rng)
	_landmarks(world, rng)
	_dhaka_features(world, rng)
	_vehicles_and_props(world, rng)
	_weapon_and_supply_crates(world)

	_clue(world, AREA1, 0)
	_clue(world, AREA2, 1)
	_clue(world, AREA3, 2)
	var hq := _compound(world, rng)

	var clues: Array = []
	for c in world.get_children():
		if c.is_in_group("clue"):
			clues.append(c)

	return {
		"clues": clues,
		"cage": hq["cage"],
		"hq_position": HQ,
		"building_rects": building_rects,
		"road_lines": GRID_LINES,
	}


# ---------------------------------------------------------------- environment

static func _environment(world: Node3D) -> void:
	var high := Globals.graphics_quality != "fast"

	var sky_shader := Shader.new()
	sky_shader.code = """
shader_type sky;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
	           mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.04;
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 zenith = vec3(0.11, 0.40, 0.84);
	vec3 mid = vec3(0.32, 0.62, 0.94);
	vec3 horiz = vec3(0.66, 0.84, 0.98);
	vec3 col = mix(horiz, mid, smoothstep(0.0, 0.28, h));
	col = mix(col, zenith, smoothstep(0.22, 0.85, h));

	// Bright daytime sun glow
	vec3 sun_dir = normalize(LIGHT0_DIRECTION);
	float sun_dot = max(dot(d, sun_dir), 0.0);
	col += vec3(1.0, 0.95, 0.82) * pow(sun_dot, 16.0) * 0.35;
	col += vec3(1.0, 0.98, 0.90) * smoothstep(0.9985, 0.9996, sun_dot) * 2.5;

	// Fluffy white daytime cumulus clouds
	if (d.y > 0.02) {
		vec2 uv = d.xz / (d.y + 0.18) * 0.85 + vec2(TIME * 0.006, TIME * 0.002);
		float c = fbm(uv * 1.35);
		float cloud_mask = smoothstep(0.47, 0.78, c) * smoothstep(0.02, 0.18, d.y);
		vec3 cloud_shade = mix(vec3(0.76, 0.83, 0.92), vec3(1.0, 0.99, 0.96), smoothstep(0.45, 0.82, c));
		col = mix(col, cloud_shade, cloud_mask * 0.88);
	}
	if (d.y < 0.0) {
		col = mix(horiz * 0.75, vec3(0.14, 0.22, 0.30), clamp(-d.y * 4.0, 0.0, 1.0));
	}
	COLOR = col;
}
"""
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = sky_shader
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.68
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	var renderer := str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus"))
	env.ssao_enabled = high and renderer == "forward_plus" and not ("opengl3" in OS.get_cmdline_args())
	env.ssao_radius = 1.35
	env.ssao_intensity = 1.5
	env.glow_enabled = high
	env.glow_intensity = 0.32
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.05
	env.fog_enabled = high
	env.fog_light_color = Color(0.68, 0.82, 0.95)
	env.fog_light_energy = 0.85
	env.fog_density = 0.0048
	env.fog_sky_affect = 0.38
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.18

	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.18
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.6
	sun.directional_shadow_max_distance = 140.0 if high else 85.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	world.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.55, 0.74, 0.98)
	fill.light_energy = 0.44
	fill.rotation_degrees = Vector3(-25, 145, 0)
	fill.shadow_enabled = false
	world.add_child(fill)

	# Atmospheric floating dust / embers across the ruined city
	var dust := CPUParticles3D.new()
	dust.amount = 140 if high else 60
	dust.lifetime = 8.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(110.0, 8.0, 110.0)
	dust.direction = Vector3(0.4, 0.15, -0.2)
	dust.spread = 25.0
	dust.initial_velocity_min = 0.3
	dust.initial_velocity_max = 1.1
	dust.gravity = Vector3(0.05, 0.02, 0.0)
	dust.scale_amount_min = 0.04
	dust.scale_amount_max = 0.09
	var dmesh := SphereMesh.new()
	dmesh.radius = 0.5
	dmesh.height = 1.0
	dust.mesh = dmesh
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.albedo_color = Color(1.0, 0.78, 0.48, 0.35)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.material_override = dmat
	dust.position = Vector3(0, 4.5, 0)
	world.add_child(dust)


static func _ground(world: Node3D) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(MAP + 40.0, MAP + 40.0)
	mi.mesh = pm
	mi.material_override = PBR.asphalt_mat(0.16)
	mi.position.y = -0.02
	world.add_child(mi)

	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"
	ground_body.collision_layer = Globals.LAYER_WORLD
	ground_body.collision_mask = 0
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(MAP + 40.0, 4.0, MAP + 40.0)
	ground_shape.shape = ground_box
	ground_shape.position.y = -2.0
	ground_body.add_child(ground_shape)
	world.add_child(ground_body)


# ---------------------------------------------------------------- streets

static func _streets(world: Node3D, _rng: RandomNumberGenerator) -> void:
	var straight := "res://assets/models/streets/Street_Straight.fbx"
	var cross4 := "res://assets/models/streets/Street_4Way.fbx"
	var lamp_s := "res://assets/models/streets/Streetlight_Single.fbx"
	var traffic := "res://assets/models/streets/TrafficLight.fbx"
	var stop_sign := "res://assets/models/streets/Sign_Stop.fbx"

	var road_coords: Array[float] = []
	for g in GRID_LINES:
		road_coords.append(g)

	# Place 12m x 12m street tiles along [-108..+108] in 12m steps for every grid avenue
	for i in range(-9, 10): # -108 to +108 in steps of 12
		var c := float(i) * 12.0
		var is_grid_c := false
		for g in road_coords:
			if absf(c - g) < 0.5:
				is_grid_c = true
				break
		if is_grid_c:
			for j in range(-9, 10):
				var o := float(j) * 12.0
				# Keep Don's compound interior clear of road tiles
				if absf(o - HQ.z) < 20.0 and absf(c - HQ.x) < 16.0:
					continue
				var is_grid_o := false
				for g2 in road_coords:
					if absf(o - g2) < 0.5:
						is_grid_o = true
						break
				if is_grid_o:
					# 4-way intersection at (c, o)
					_place_prop(world, cross4, Vector3(c, -0.145, o), 0.0, Vector3(6.0, 1.0, 6.0), false)
					# Streetlamp & traffic light on corner
					if absf(c) <= 36.5 and absf(o) <= 36.5:
						_place_prop(world, traffic, Vector3(c + 5.2, 0.0, o + 5.2), 0.0, Vector3.ONE * 5.2, true, Vector3(0.4, 4.4, 0.4))
						_street_lamp(world, lamp_s, Vector3(c - 5.2, 0.0, o - 5.2), -PI * 0.25, true)
				else:
					# Straight N-S road along x = c
					_place_prop(world, straight, Vector3(c, -0.145, o), PI * 0.5, Vector3(6.0, 1.0, 6.0), false)
					if j % 3 == 0:
						var side := 5.2 if (j % 2 == 0) else -5.2
						_street_lamp(world, lamp_s, Vector3(c + side, 0.0, o), PI * 0.5 if side > 0 else -PI * 0.5, false)
		else:
			# E-W straight road tiles along every grid z = g
			for g in road_coords:
				if absf(g - HQ.z) < 20.0 and absf(c - HQ.x) < 16.0:
					continue
				_place_prop(world, straight, Vector3(c, -0.145, g), 0.0, Vector3(6.0, 1.0, 6.0), false)
				if i % 3 == 0:
					var side := 5.2 if (i % 2 == 0) else -5.2
					_street_lamp(world, lamp_s, Vector3(c, 0.0, g + side), 0.0 if side > 0 else PI, false)

	# Stop signs near key avenues
	for sp in [Vector3(5.3, 0.0, 42.0), Vector3(-5.3, 0.0, -30.0), Vector3(-42.0, 0.0, 5.3)]:
		_place_prop(world, stop_sign, sp, 0.0, Vector3.ONE * 4.8, true, Vector3(0.3, 2.5, 0.3))


static func _street_lamp(world: Node3D, path: String, pos: Vector3, yaw: float, with_light: bool) -> void:
	_place_prop(world, path, pos, yaw, Vector3.ONE * 5.0, true, Vector3(0.35, 5.2, 0.35))
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	bulb.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.86, 0.55)
	bulb.material_override = m
	bulb.position = pos + Vector3(0, 5.15, 0)
	world.add_child(bulb)
	if with_light:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.82, 0.52)
		l.light_energy = 2.4
		l.omni_range = 16.0
		l.position = pos + Vector3(0, 5.0, 0)
		world.add_child(l)


# ------------------------------------------------------- boundary & skyline

static func _boundary_and_skyline(world: Node3D, rng: RandomNumberGenerator) -> void:
	var half := MAP * 0.5 - 2.0
	var segments: Array = []
	for side in 4:
		for s in 10:
			var offset := -half + 12.0 + s * 24.0
			var h := rng.randf_range(4.0, 8.5)
			if side < 2:
				segments.append([Vector3(offset, h * 0.5, -half if side == 0 else half), Vector3(22.0, h, 1.6), rng.randf_range(-0.04, 0.04)])
			else:
				segments.append([Vector3(-half if side == 2 else half, h * 0.5, offset), Vector3(1.6, h, 22.0), 0.0])

	# Distant Dhaka skyline towers (West/North/South; leave East open for River & Bridge!)
	for i in 44:
		var ang := TAU * float(i) / 44.0 + rng.randf_range(-0.04, 0.04)
		var cx := cos(ang)
		if cx > 0.35:
			continue
		var dist := rng.randf_range(148.0, 195.0)
		var w := rng.randf_range(12.0, 24.0)
		var d := rng.randf_range(12.0, 24.0)
		var h := rng.randf_range(24.0, 66.0)
		var p := Vector3(cx * dist, h * 0.5, sin(ang) * dist)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, d)
		mi.mesh = bm
		var fk: String = FACADES_TOWER[i % FACADES_TOWER.size()]
		mi.material_override = PBR.facade_mat(fk, 0.075, Color(0.62, 0.64, 0.68))
		mi.position = p
		mi.rotation.y = rng.randf_range(-0.15, 0.15)
		world.add_child(mi)

	_boxes_multimesh(world, segments, true)

	for side in 4:
		var body := StaticBody3D.new()
		body.collision_layer = Globals.LAYER_WORLD
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(MAP, 20.0, 2.0) if side < 2 else Vector3(2.0, 20.0, MAP)
		cs.shape = shape
		body.add_child(cs)
		body.position = Vector3(0, 10, -half - 1.0) if side == 0 else (
			Vector3(0, 10, half + 1.0) if side == 1 else
			(Vector3(-half - 1.0, 10, 0) if side == 2 else Vector3(half + 1.0, 10, 0)))
		world.add_child(body)


# -------------------------------------------------------------- city blocks

static func _city_blocks(world: Node3D, rng: RandomNumberGenerator) -> Array:
	var rects: Array = []
	var special := [AREA1, AREA2, AREA3, HQ, SPAWN]

	for bx in BLOCK_CENTERS:
		for bz in BLOCK_CENTERS:
			var center := Vector3(bx, 0, bz)
			var is_special := false
			for sp in special:
				if Vector2(bx, bz).distance_to(Vector2(sp.x, sp.z)) < 20.0:
					is_special = true
					break
			# Keep Don's compound wider footprint clear
			if absf(bx) <= 22.0 and bz <= -72.0:
				is_special = true
			if is_special:
				continue

			# Place 1–2 realistic Dhaka concrete/glass/brick buildings + trees per 24x24m block
			var layout := rng.randi() % 3
			if layout == 0:
				var w := rng.randf_range(13.0, 18.0)
				var d := rng.randf_range(11.0, 15.0)
				var h := rng.randf_range(16.0, 29.0)
				var yaw := float(rng.randi() % 4) * (PI * 0.5)
				var fk: String = FACADES_TOWER[rng.randi() % FACADES_TOWER.size()]
				var r := BuildingBuilder.build_tower(world, center + Vector3(0, 0, rng.randf_range(-1.5, 1.5)), w, d, h, yaw, fk, rng)
				rects.append(r)
				_place_tree(world, rng, center + Vector3(9.2, 0, 9.2))
				_place_tree(world, rng, center + Vector3(-9.2, 0, -9.2))
			elif layout == 1:
				for k in 2:
					var off := Vector3(-6.0 if k == 0 else 6.0, 0, rng.randf_range(-2.5, 2.5))
					var w2 := rng.randf_range(8.5, 10.5)
					var d2 := rng.randf_range(10.0, 14.0)
					var h2 := rng.randf_range(11.0, 19.5)
					var yaw2 := 0.0 if (k == 0) else PI
					var fk2: String = FACADES_APT[rng.randi() % FACADES_APT.size()]
					var r2 := BuildingBuilder.build_apartment(world, center + off, w2, d2, h2, yaw2, fk2, rng)
					rects.append(r2)
				_place_tree(world, rng, center + Vector3(0, 0, 9.2))
			else:
				var fk3: String = FACADES_APT[rng.randi() % FACADES_APT.size()]
				var r3 := BuildingBuilder.build_apartment(world, center + Vector3(-5.0, 0, -4.5), 11.0, 10.5, rng.randf_range(10.5, 16.0), 0.0, fk3, rng)
				rects.append(r3)
				_place_tree(world, rng, center + Vector3(6.5, 0, 6.0))
				_place_tree(world, rng, center + Vector3(-6.5, 0, 6.5))
				_place_prop(world, "res://assets/models/nature/Rock1.fbx", center + Vector3(6.0, 0, -5.0), rng.randf_range(0, TAU), Vector3.ONE * 1.1, true)
				_place_prop(world, "res://assets/models/nature/Bush1.fbx", center + Vector3(2.0, 0, 7.2), rng.randf_range(0, TAU), Vector3.ONE * 1.3, false)

	return rects


static func _landmarks(world: Node3D, rng: RandomNumberGenerator) -> void:
	# AREA 1: Old Market (weathered brick & corrugated-metal shop stalls with Bengali signs)
	var signs := ["ঢাকা স্টোর", "পুরাতন বাজার", "হোটেল", "হার্ডওয়্যার"]
	for k in 4:
		var ang := TAU * float(k) / 4.0 + 0.4
		var p := AREA1 + Vector3(cos(ang) * 9.5, 0, sin(ang) * 9.5)
		BuildingBuilder.build_market_stall(world, p, -ang + PI * 0.5, signs[k])
	_barrel(world, AREA1 + Vector3(-5.5, 0, 4.5), true)
	_place_tree(world, rng, AREA1 + Vector3(9.5, 0, -8.5))

	# AREA 2: Ruined Hospital (concrete & glass medical building with ambulance porch & red cross)
	BuildingBuilder.build_hospital(world, AREA2 + Vector3(7.5, 0, -6.5), 0.0)
	_place_prop(world, "res://assets/models/vehicles/Cop_SUV.fbx", AREA2 + Vector3(-7.5, 0, 5.5), 0.45, Vector3.ONE * 1.15, true)
	_barrel(world, AREA2 + Vector3(-4.5, 0, -6.5), true)

	# AREA 3: Radio Tower + brick/concrete relay station
	_radio_tower(world, AREA3 + Vector3(-6.0, 0, -6.0))
	BuildingBuilder.build_apartment(world, AREA3 + Vector3(7.0, 0, -5.5), 8.5, 8.5, 9.5, -PI * 0.5, "facade_office", rng)
	_place_prop(world, "res://assets/models/vehicles/Cop.fbx", AREA3 + Vector3(6.0, 0, 6.5), -0.6, Vector3.ONE * 1.15, true)
	_barrel(world, AREA3 + Vector3(-7.0, 0, 5.5), true)


static func _radio_tower(world: Node3D, pos: Vector3) -> void:
	var tower := Node3D.new()
	tower.position = pos
	world.add_child(tower)
	var steel := Color(0.24, 0.25, 0.27)
	var red := Color(0.78, 0.18, 0.14)
	for sx in [-1.1, 1.1]:
		for sz in [-1.1, 1.1]:
			_box(tower, Vector3(0.22, 18.0, 0.22), Vector3(sx * 0.7, 9.0, sz * 0.7), steel)
	for y in [3.5, 7.5, 11.5, 15.5]:
		var w := lerpf(1.7, 1.2, y / 16.0)
		_box(tower, Vector3(w, 0.25, w), Vector3(0, y, 0), red if int(y) % 2 == 1 else steel)
	_emissive_box(tower, Vector3(0.5, 0.5, 0.5), Vector3(0, 18.5, 0), Color(1.0, 0.2, 0.15), 3.0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.22, 0.15)
	l.light_energy = 2.0
	l.omni_range = 14.0
	l.position = Vector3(0, 18.6, 0)
	tower.add_child(l)
	var body := StaticBody3D.new()
	body.collision_layer = Globals.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.4, 18.0, 2.4)
	cs.shape = sh
	cs.position.y = 9.0
	body.add_child(cs)
	tower.add_child(body)


# ------------------------------------------------------- vehicles & props

static func _dhaka_features(world: Node3D, rng: RandomNumberGenerator) -> void:
	# Elevated Dhaka Metro Rail Viaduct along East avenue (x = 41)
	BuildingBuilder.build_metro_viaduct(world, 41.5, -108.0, 108.0)
	# Buriganga/Hatirjheel River & Cable-Stayed Bridge on the East horizon
	BuildingBuilder.build_river_and_bridge(world)
	# Mosque with dome & tall minaret on West side
	BuildingBuilder.build_mosque(world, Vector3(-118.0, 0.0, -28.0))
	# Prominent Bangladesh Flag Water Tank & "ঢাকা" Signboard visible near Spawn avenue
	BuildingBuilder.build_flag_tower(world, Vector3(-10.5, 0.0, 74.0))
	BuildingBuilder.build_dhaka_signboard(world, Vector3(-14.5, 13.5, 48.0), 0.22)
	# Red-Green Dhaka Local Buses along avenues
	BuildingBuilder.build_dhaka_bus(world, Vector3(3.4, 0.0, 42.0), 0.06)
	BuildingBuilder.build_dhaka_bus(world, Vector3(-36.0, 0.0, -8.0), PI * 0.52)
	# Flying birds high in the blue sky
	for i in 10:
		var bird := Node3D.new()
		var bp := Vector3(rng.randf_range(-40, 60), rng.randf_range(26, 38), rng.randf_range(-70, 30))
		bird.position = bp
		bird.rotation.y = rng.randf_range(-0.6, 0.6)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.08, 0.09, 0.11)
		var w1 := _box(bird, Vector3(0.45, 0.04, 0.14), Vector3(-0.2, 0, 0), Color(0.08, 0.09, 0.11))
		w1.rotation.z = 0.35
		w1.material_override = mat
		var w2 := _box(bird, Vector3(0.45, 0.04, 0.14), Vector3(0.2, 0, 0), Color(0.08, 0.09, 0.11))
		w2.rotation.z = -0.35
		w2.material_override = mat
		world.add_child(bird)


static func _vehicles_and_props(world: Node3D, rng: RandomNumberGenerator) -> void:
	# Heroic vehicles parked along avenues & intersections (free of Spawn & Plazas)
	var spots := [
		[Vector3(-3.6, 0, 84.0), 0.12, 0],
		[Vector3(3.8, 0, 56.0), PI + 0.08, 4],
		[Vector3(-36.0, 0, 24.0), 0.15, 6],
		[Vector3(36.0, 0, -18.0), -0.25, 3],
		[Vector3(-18.0, 0, 0.0), PI * 0.5 + 0.1, 1],
		[Vector3(18.0, 0, 36.0), PI * 0.5 - 0.1, 5],
		[Vector3(3.6, 0, -24.0), 0.2, 7],
		[Vector3(-36.0, 0, -18.0), PI - 0.15, 2],
		[Vector3(72.0, 0, -22.0), 0.05, 0],
		[Vector3(-72.0, 0, 16.0), -0.1, 3],
		[Vector3(24.0, 0, -72.0), PI * 0.5, 6],
		[Vector3(-24.0, 0, -72.0), -PI * 0.5, 4],
		[Vector3(36.0, 0, 72.0), 0.4, 2],
		[Vector3(-36.0, 0, 88.0), -0.35, 1],
		[Vector3(72.0, 0, 56.0), 0.1, 5],
		[Vector3(-72.0, 0, -82.0), 0.3, 7],
	]
	for sp in spots:
		var path: String = VEHICLES[int(sp[2]) % VEHICLES.size()]
		_place_prop(world, path, sp[0], float(sp[1]), Vector3.ONE * 1.15, true)

	# Roadblock traffic cones & concrete Jersey barriers near intersections
	for cp in [Vector3(-2.5, 0, 70.0), Vector3(2.5, 0, 70.0), Vector3(0.0, 0, -48.0), Vector3(2.0, 0, -48.0)]:
		_place_prop(world, "res://assets/models/vehicles/TrafficCone.fbx", cp, 0.0, Vector3.ONE * 0.55, false)
	for jb in [
		[Vector3(-3.6, 0.48, 69.0), 0.1],
		[Vector3(3.6, 0.48, 69.0), -0.15],
		[Vector3(-3.2, 0.48, -47.0), -0.08],
		[Vector3(3.4, 0.48, -47.0), 0.12],
	]:
		_jersey_barrier(world, jb[0], float(jb[1]))

	# Extra burning barrels + smoke columns
	for bp in [Vector3(11.0, 0, 76.0), Vector3(-11.0, 0, 14.0), Vector3(22.0, 0, -34.0), Vector3(-22.0, 0, -22.0)]:
		_barrel(world, bp, true)

	for i in 5:
		var p := Vector3(rng.randf_range(-88, 88), 0, rng.randf_range(-80, 80))
		_smoke(world, p)

	# Light urban debris along curbs
	var debris: Array = []
	for i in 180:
		var p := Vector3(rng.randf_range(-110, 110), 0, rng.randf_range(-110, 110))
		var s := rng.randf_range(0.14, 0.45)
		debris.append([Vector3(p.x, s * 0.3, p.z), Vector3(s, s * 0.5, s * rng.randf_range(0.7, 1.3)),
			CONCRETE[rng.randi() % CONCRETE.size()].darkened(0.15), rng.randf_range(0, TAU)])
	_boxes_multimesh(world, debris, false)


static func _weapon_and_supply_crates(world: Node3D) -> void:
	# Place discoverable Free Fire / PUBG style weapon & armor crates at strategic landmarks
	var drops := [
		["shotgun", AREA1 + Vector3(3.5, 0, 3.0)],
		["smg", AREA2 + Vector3(-4.0, 0, 2.5)],
		["sniper", AREA3 + Vector3(3.5, 0, 3.0)],
		["armor", Vector3(4.5, 0, 86.0)],
		["ammo", Vector3(-4.5, 0, 32.0)],
		["health", Vector3(0.0, 0, -52.0)],
		["armor", Vector3(0.0, 0, -64.0)],
	]
	for d in drops:
		var p := Pickup.new()
		p.kind = str(d[0])
		p.amount = 60 if d[0] == "ammo" else 40
		p.position = d[1]
		world.add_child(p)


# --------------------------------------------------------------------- clues

static func _clue(world: Node3D, pos: Vector3, idx: int) -> void:
	var clue := Clue.new()
	clue.index = idx
	clue.position = Vector3(pos.x, 0.9, pos.z)
	world.add_child(clue)


# ------------------------------------------------------------------ compound

static func _compound(world: Node3D, rng: RandomNumberGenerator) -> Dictionary:
	var p := HQ
	var wall_mat := Color(0.24, 0.24, 0.23)
	_wall(world, p + Vector3(-16, 2.0, 0), Vector3(1.0, 4.0, 40), wall_mat)
	_wall(world, p + Vector3(16, 2.0, 0), Vector3(1.0, 4.0, 40), wall_mat)
	_wall(world, p + Vector3(0, 2.0, -19.5), Vector3(33, 4.0, 1.0), wall_mat)
	_wall(world, p + Vector3(-9.5, 2.0, 19.5), Vector3(14, 4.0, 1.0), wall_mat)
	_wall(world, p + Vector3(9.5, 2.0, 19.5), Vector3(14, 4.0, 1.0), wall_mat)

	# Compound asphalt floor pad
	var pad := _box(world, Vector3(32.0, 0.08, 39.0), p + Vector3(0, 0.02, 0), Color(0.14, 0.14, 0.15), 0.95)
	pad.material_override = PBR.asphalt_mat(0.22)

	# Sandbags along inner walls (textured)
	for i in 10:
		_sandbag(world, p + Vector3(-14.5, 0.4, -16.0 + i * 3.4), Vector3(1.4, 0.8, 2.0))
		_sandbag(world, p + Vector3(14.5, 0.4, -16.0 + i * 3.4), Vector3(1.4, 0.8, 2.0))

	# Watchtowers with floodlights
	for sx in [-14.0, 14.0]:
		_wall(world, p + Vector3(sx, 3.0, -17.0), Vector3(2.5, 6.0, 2.5), Color(0.2, 0.2, 0.19))
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.86, 0.6)
		lamp.light_energy = 3.2
		lamp.omni_range = 28.0
		lamp.position = p + Vector3(sx, 6.5, -16.0)
		world.add_child(lamp)

	# Don's getaway SportsCar inside courtyard
	_place_prop(world, "res://assets/models/vehicles/SportsCar2.fbx", p + Vector3(9.5, 0.05, -8.0), -0.5, Vector3.ONE * 1.15, true)

	# Boss platform
	_wall(world, p + Vector3(0, 0.2, -6.0), Vector3(12, 0.4, 8), Color(0.18, 0.17, 0.16))

	# Cage for Eva (with solid CageLock collider until boss dies)
	var cage := Node3D.new()
	cage.name = "Cage"
	cage.position = p + Vector3(0, 0, -14.0)
	world.add_child(cage)
	var cage_col := Color(0.18, 0.18, 0.19)
	for sx in [-1.8, 1.8]:
		for sz in [-1.8, 1.8]:
			_box(cage, Vector3(0.18, 3.2, 0.18), Vector3(sx, 1.6, sz), cage_col)
	_box(cage, Vector3(4.0, 0.2, 4.0), Vector3(0, 3.3, 0), cage_col)
	_box(cage, Vector3(4.0, 0.15, 4.0), Vector3(0, 0.08, 0), Color(0.25, 0.22, 0.18))
	var bars := Node3D.new()
	bars.name = "Bars"
	cage.add_child(bars)
	for i in 7:
		var bx: float = -1.5 + i * 0.5
		_box(bars, Vector3(0.06, 3.0, 0.06), Vector3(bx, 1.6, -1.85), cage_col)
		_box(bars, Vector3(0.06, 3.0, 0.06), Vector3(bx, 1.6, 1.85), cage_col)
	for i in 5:
		var bz: float = -1.5 + i * 0.75
		_box(bars, Vector3(0.06, 3.0, 0.06), Vector3(-1.85, 1.6, bz), cage_col)
		_box(bars, Vector3(0.06, 3.0, 0.06), Vector3(1.85, 1.6, bz), cage_col)

	var lock_body := StaticBody3D.new()
	lock_body.name = "CageLock"
	lock_body.collision_layer = Globals.LAYER_WORLD
	lock_body.collision_mask = 0
	var lock_cs := CollisionShape3D.new()
	var lock_sh := BoxShape3D.new()
	lock_sh.size = Vector3(3.8, 3.0, 3.8)
	lock_cs.shape = lock_sh
	lock_cs.position.y = 1.5
	lock_body.add_child(lock_cs)
	cage.add_child(lock_body)

	# Eva (unarmed hostage)
	var eva := Node3D.new()
	eva.name = "Eva"
	eva.position = Vector3(0, 0.2, 0.6)
	cage.add_child(eva)
	var visual := CharacterFactory.create("eva")
	eva.add_child(visual)
	eva.set_meta("visual", visual)
	eva.add_to_group("eva")

	var label := Label3D.new()
	label.text = "EVA"
	label.font = UI.font()
	label.font_size = 64
	label.pixel_size = 0.006
	label.position = Vector3(0, 2.4, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.6, 1.0, 0.9)
	cage.add_child(label)

	# Banner
	_emissive_box(world, Vector3(6.2, 2.2, 0.12), p + Vector3(0, 5.2, -19.0), Color(0.65, 0.08, 0.08), 0.4)

	# Tactical crates inside compound
	for i in 7:
		var cp := p + Vector3(rng.randf_range(-11, 11), 0, rng.randf_range(-11, 13))
		if cp.distance_to(p + Vector3(0, 0, -14.0)) < 4.5:
			continue
		_wall(world, cp + Vector3(0, 0.55, 0), Vector3(1.3, 1.1, 1.3), Color(0.32, 0.26, 0.17))

	return {"cage": cage}


# ------------------------------------------------------------------- helpers

static func _load_scene(path: String) -> PackedScene:
	if _scene_cache.has(path):
		return _scene_cache[path] as PackedScene
	if not ResourceLoader.exists(path):
		return null
	var res := load(path)
	if res is PackedScene:
		_scene_cache[path] = res
		return res as PackedScene
	return null


static func _model_aabb(path: String, inst: Node3D) -> AABB:
	if _aabb_cache.has(path):
		return _aabb_cache[path] as AABB
	var out := AABB()
	var first := true
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != inst:
			if cur is Node3D:
				t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var b := t * mi.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	_aabb_cache[path] = out
	return out


static func _place_prop(world: Node3D, path: String, pos: Vector3, yaw: float,
		scale_v: Vector3, with_collider: bool, custom_col: Vector3 = Vector3.ZERO) -> void:
	var ps := _load_scene(path)
	if ps == null:
		return
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return
	inst.position = pos
	inst.rotation.y = yaw
	inst.scale = scale_v
	if path.contains("/streets/Street_"):
		PBR.upgrade_street(inst)
	elif path.contains("/vehicles/") and not path.contains("TrafficCone"):
		PBR.upgrade_vehicle(inst)
		if path.contains("Cop"):
			_add_siren_light(inst)
	world.add_child(inst)

	if not with_collider:
		return
	var sz := custom_col
	var cy := sz.y * 0.5
	var cx := 0.0
	var cz := 0.0
	if sz == Vector3.ZERO:
		var aabb := _model_aabb(path, inst)
		sz = Vector3(aabb.size.x * scale_v.x, aabb.size.y * scale_v.y, aabb.size.z * scale_v.z)
		cx = (aabb.position.x + aabb.size.x * 0.5) * scale_v.x
		cy = (aabb.position.y + aabb.size.y * 0.5) * scale_v.y
		cz = (aabb.position.z + aabb.size.z * 0.5) * scale_v.z
	var body := StaticBody3D.new()
	body.collision_layer = Globals.LAYER_WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(maxf(sz.x, 0.3), maxf(sz.y, 0.6), maxf(sz.z, 0.3))
	cs.shape = sh
	cs.position = Vector3(cx, cy, cz)
	body.add_child(cs)
	body.position = pos
	body.rotation.y = yaw
	world.add_child(body)


static func _place_tree(world: Node3D, rng: RandomNumberGenerator, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rng.randf_range(0, TAU)
	world.add_child(root)

	var trunk_mat := PBR.concrete_mat(Color(0.32, 0.24, 0.16), 0.6)
	var is_palm := rng.randf() < 0.45
	if is_palm:
		var h := rng.randf_range(6.0, 8.2)
		var top_x := rng.randf_range(-0.4, 0.4)
		for seg in 5:
			var t := float(seg) / 4.0
			var cyl := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = lerpf(0.24, 0.13, t)
			cm.bottom_radius = lerpf(0.28, 0.16, t)
			cm.height = h / 4.5
			cm.radial_segments = 8
			cyl.mesh = cm
			cyl.material_override = trunk_mat
			cyl.position = Vector3(top_x * t, (t + 0.1) * h * 0.85, 0)
			root.add_child(cyl)
		var crown := Vector3(top_x, h * 0.94, 0)
		var palm_mat := PBR.leaf_mat(Color(0.20, 0.48, 0.16))
		for k in 8:
			var a := TAU * float(k) / 8.0
			var frond := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(1.4, 2.8)
			frond.mesh = qm
			frond.material_override = palm_mat
			frond.position = crown + Vector3(cos(a) * 1.25, -0.25, sin(a) * 1.25)
			frond.rotation = Vector3(-1.05, -a + PI * 0.5, 0)
			root.add_child(frond)
	else:
		var h2 := rng.randf_range(4.2, 5.8)
		var trunk := MeshInstance3D.new()
		var cm2 := CylinderMesh.new()
		cm2.top_radius = 0.20
		cm2.bottom_radius = 0.34
		cm2.height = h2 * 0.65
		cm2.radial_segments = 8
		trunk.mesh = cm2
		trunk.material_override = trunk_mat
		trunk.position.y = h2 * 0.32
		root.add_child(trunk)
		var fmat := PBR.leaf_mat(Color(0.18, 0.44, 0.15) if rng.randf() < 0.5 else Color(0.24, 0.50, 0.17))
		for k in 14:
			var a := TAU * float(k) / 7.0 + rng.randf_range(-0.3, 0.3)
			var r := rng.randf_range(0.4, 1.45)
			var y := h2 * 0.62 + rng.randf_range(-0.4, 1.2)
			var card := MeshInstance3D.new()
			var qm := QuadMesh.new()
			var s := rng.randf_range(1.6, 2.5)
			qm.size = Vector2(s, s)
			card.mesh = qm
			card.material_override = fmat
			card.position = Vector3(cos(a) * r, y, sin(a) * r)
			card.rotation = Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(0, TAU), rng.randf_range(-0.4, 0.4))
			root.add_child(card)

	var body := StaticBody3D.new()
	body.collision_layer = Globals.LAYER_WORLD
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.6, 3.6, 0.6)
	cs.shape = sh
	cs.position.y = 1.8
	body.add_child(cs)
	root.add_child(body)


static func _boxes_multimesh(world: Node3D, parts: Array, shadows: bool) -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bm
	mm.instance_count = parts.size()
	for i in parts.size():
		var d: Array = parts[i]
		var pos: Vector3 = d[0]
		var sz: Vector3 = d[1]
		var col: Color = CONCRETE[i % CONCRETE.size()].darkened(0.28) if d.size() <= 2 or not (d[2] is Color) else d[2]
		var yaw: float = float(d[2]) if d.size() == 3 and not (d[2] is Color) else (float(d[3]) if d.size() > 3 else 0.0)
		var b := Basis(Vector3.UP, yaw).scaled(sz)
		mm.set_instance_transform(i, Transform3D(b, pos))
		mm.set_instance_color(i, col)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mmi)


static func _barrel(world: Node3D, pos: Vector3, fire: bool) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Globals.LAYER_WORLD
	body.position = pos
	world.add_child(body)

	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.42
	shape.height = 1.0
	cs.shape = shape
	cs.position.y = 0.5
	body.add_child(cs)

	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.42
	cm.height = 1.0
	cm.radial_segments = 12
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.22, 0.12) if fire else Color(0.2, 0.28, 0.24)
	m.roughness = 0.8
	m.metallic = 0.3
	mi.material_override = m
	mi.position.y = 0.5
	body.add_child(mi)

	if fire:
		var flame := CPUParticles3D.new()
		flame.amount = 20
		flame.lifetime = 0.8
		flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		flame.emission_sphere_radius = 0.25
		flame.direction = Vector3.UP
		flame.spread = 12.0
		flame.initial_velocity_min = 0.6
		flame.initial_velocity_max = 1.8
		flame.gravity = Vector3(0, 1.2, 0)
		flame.scale_amount_min = 0.25
		flame.scale_amount_max = 0.6
		flame.color = Color(1.0, 0.55, 0.15)
		var pm := SphereMesh.new()
		pm.radius = 0.16
		pm.height = 0.32
		flame.mesh = pm
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.albedo_color = Color(1.0, 0.5, 0.12)
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		flame.material_override = fm
		flame.position.y = 1.05
		body.add_child(flame)

		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.2)
		light.light_energy = 1.8
		light.omni_range = 8.0
		light.position.y = 1.3
		body.add_child(light)
		var ftw := light.create_tween().set_loops()
		ftw.tween_property(light, "light_energy", 2.6, 0.16)
		ftw.tween_property(light, "light_energy", 1.2, 0.12)
		ftw.tween_property(light, "light_energy", 2.2, 0.20)
		ftw.tween_property(light, "light_energy", 1.5, 0.15)


static func _smoke(world: Node3D, pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.6
	p.direction = Vector3.UP
	p.spread = 18.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0.15, 0.4, 0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = Color(0.22, 0.2, 0.18, 0.22)
	var sm := SphereMesh.new()
	sm.radius = 0.6
	sm.height = 1.2
	p.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.2, 0.19, 0.18, 0.16)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = m
	p.position = pos + Vector3(0, 2.0, 0)
	world.add_child(p)


static func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rough: float = 0.95) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _emissive_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, energy: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _wall(world: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Globals.LAYER_WORLD
	world.add_child(body)
	body.position = pos
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	var mi := _box(body, size, Vector3.ZERO, color)
	mi.material_override = PBR.concrete_mat(color, 0.28)


static func _sandbag(world: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Globals.LAYER_WORLD
	world.add_child(body)
	body.position = pos
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	var mi := _box(body, size, Vector3.ZERO, Color(0.42, 0.38, 0.27))
	mi.material_override = PBR.sandbag_mat()


static func _jersey_barrier(world: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Globals.LAYER_WORLD
	body.position = pos
	body.rotation.y = yaw
	world.add_child(body)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.8, 0.96, 0.65)
	cs.shape = sh
	body.add_child(cs)
	var base := _box(body, Vector3(2.8, 0.38, 0.65), Vector3(0, -0.28, 0), Color(0.35, 0.34, 0.32))
	base.material_override = PBR.concrete_mat(Color(0.38, 0.37, 0.35), 0.35)
	var top := _box(body, Vector3(2.8, 0.58, 0.36), Vector3(0, 0.18, 0), Color(0.42, 0.40, 0.36))
	top.material_override = PBR.concrete_mat(Color(0.46, 0.44, 0.40), 0.35)
	_emissive_box(body, Vector3(0.45, 0.14, 0.38), Vector3(-0.9, 0.32, 0), Color(0.95, 0.55, 0.12), 0.8)
	_emissive_box(body, Vector3(0.45, 0.14, 0.38), Vector3(0.9, 0.32, 0), Color(0.95, 0.55, 0.12), 0.8)


static func _add_siren_light(car: Node3D) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(0.2, 0.5, 1.0)
	l.light_energy = 1.6
	l.omni_range = 8.0
	l.position = Vector3(0, 1.85, 0)
	car.add_child(l)
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "light_color", Color(1.0, 0.18, 0.15), 0.25)
	tw.tween_property(l, "light_color", Color(0.18, 0.45, 1.0), 0.25)
