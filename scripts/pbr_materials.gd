class_name PBR
extends RefCounted
## Real photographic CC0 PBR textures (AmbientCG 1K-JPG) + material builders
## for Dhaka asphalt roads, paving-stone sidewalks, concrete, brick, building facades and vehicles.

const TEX_DIR := "res://assets/textures/"

static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func _tex(file: String) -> Texture2D:
	if _tex_cache.has(file):
		return _tex_cache[file] as Texture2D
	var path := TEX_DIR + file
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		if t != null:
			_tex_cache[file] = t
			return t
	return null


static func _pbr_mat(cache_key: String, prefix: String, tint: Color, scale_uv: float,
		rough_mult: float = 1.0, metal_mult: float = 0.0, normal_scale: float = 0.85,
		emission_energy: float = 0.0, triplanar: bool = true) -> StandardMaterial3D:
	if _mat_cache.has(cache_key):
		return _mat_cache[cache_key] as StandardMaterial3D

	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	var col := _tex(prefix + "_color.jpg")
	if col != null:
		m.albedo_texture = col
	var nrm := _tex(prefix + "_normal.jpg")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = normal_scale
	var rgh := _tex(prefix + "_roughness.jpg")
	if rgh != null:
		m.roughness_texture = rgh
	m.roughness = rough_mult
	var met := _tex(prefix + "_metalness.jpg")
	if met != null:
		m.metallic_texture = met
		m.metallic = 1.0 if metal_mult <= 0.0 else metal_mult
	elif metal_mult > 0.0:
		m.metallic = metal_mult
	var emi := _tex(prefix + "_emission.jpg")
	if emi != null and emission_energy > 0.0:
		m.emission_enabled = true
		m.emission_texture = emi
		m.emission = Color(1.0, 0.88, 0.68)
		m.emission_energy_multiplier = emission_energy

	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * scale_uv

	_mat_cache[cache_key] = m
	return m


static func asphalt_mat(scale_uv: float = 0.14) -> StandardMaterial3D:
	return _pbr_mat("asphalt_%.2f" % scale_uv, "asphalt", Color(0.55, 0.55, 0.56), scale_uv, 0.82, 0.0, 0.95)


static func sidewalk_mat() -> StandardMaterial3D:
	return _pbr_mat("sidewalk", "sidewalk", Color(0.56, 0.54, 0.50), 0.32, 0.92, 0.0, 0.85)


static func concrete_mat(tint: Color = Color(0.68, 0.66, 0.63), scale_uv: float = 0.22) -> StandardMaterial3D:
	var k := "conc_%s_%.2f" % [tint.to_html(false), scale_uv]
	return _pbr_mat(k, "concrete", tint, scale_uv, 0.92, 0.0, 0.75)


static func brick_mat(tint: Color = Color(0.76, 0.68, 0.62), scale_uv: float = 0.28) -> StandardMaterial3D:
	var k := "brick_%s_%.2f" % [tint.to_html(false), scale_uv]
	return _pbr_mat(k, "bricks", tint, scale_uv, 0.92, 0.0, 0.85)


static func facade_mat(kind: String, scale_uv: float = 0.085, tint: Color = Color(0.56, 0.56, 0.58)) -> StandardMaterial3D:
	var k := "fac_%s_%s_%.3f" % [kind, tint.to_html(false), scale_uv]
	var emi := 0.35 if kind in ["facade_apt1", "facade_apt2", "facade_tower", "facade_office"] else 0.0
	var rgh := 0.42 if kind.contains("glass") else 0.72
	return _pbr_mat(k, kind, tint, scale_uv, rgh, 0.0, 0.9, emi, true)


static func metal_mat(color: Color = Color(0.2, 0.22, 0.24), rough: float = 0.42, metallic: float = 0.82) -> StandardMaterial3D:
	var k := "met_%s_%.2f_%.2f" % [color.to_html(false), rough, metallic]
	if _mat_cache.has(k):
		return _mat_cache[k] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metallic
	_mat_cache[k] = m
	return m


static func sandbag_mat() -> StandardMaterial3D:
	return concrete_mat(Color(0.45, 0.39, 0.28), 0.45)


static func water_mat() -> StandardMaterial3D:
	if _mat_cache.has("water"):
		return _mat_cache["water"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.34, 0.48)
	m.roughness = 0.08
	m.metallic = 0.25
	var nrm := _tex("asphalt_normal.jpg")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.22
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.06
	_mat_cache["water"] = m
	return m


static func flag_tank_mat() -> StandardMaterial3D:
	if _mat_cache.has("flag_tank"):
		return _mat_cache["flag_tank"] as StandardMaterial3D
	var w := 128
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg := Color(0.04, 0.36, 0.20)
	var red := Color(0.84, 0.12, 0.14)
	var cx1 := float(w) * 0.25
	var cx2 := float(w) * 0.75
	var cy := float(h) * 0.50
	var rad := float(h) * 0.26
	for y in h:
		for x in w:
			var d1 := Vector2(float(x) - cx1, float(y) - cy).length()
			var d2 := Vector2(float(x) - cx2, float(y) - cy).length()
			img.set_pixel(x, y, red if (d1 <= rad or d2 <= rad) else bg)
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.52
	m.metallic = 0.15
	_mat_cache["flag_tank"] = m
	return m


static func leaf_mat(tint: Color = Color(0.18, 0.42, 0.14)) -> StandardMaterial3D:
	var k := "leaf_" + tint.to_html(false)
	if _mat_cache.has(k):
		return _mat_cache[k] as StandardMaterial3D
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in sz:
		for x in sz:
			var u := (float(x) / float(sz) - 0.5) * 2.0
			var v := (float(y) / float(sz) - 0.5) * 2.0
			# Tapered organic leaf-cluster silhouette
			var r := sqrt(u * u * 1.35 + v * v * 0.95)
			var jagged := sin(atan2(v, u) * 7.0) * 0.12
			var inside := r < (0.82 + jagged)
			var shade := clampf(0.75 + 0.35 * (1.0 - r), 0.5, 1.1)
			img.set_pixel(x, y, Color(tint.r * shade, tint.g * shade, tint.b * shade, 1.0 if inside else 0.0))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.78
	_mat_cache[k] = m
	return m


static func upgrade_street(inst: Node3D) -> void:
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var orig := mi.mesh.surface_get_material(s)
			var nm := (orig.resource_name if orig != null else "").to_lower()
			if nm.contains("black"):
				mi.set_surface_override_material(s, asphalt_mat(0.16))
			elif nm.contains("grey") or nm.contains("gray"):
				mi.set_surface_override_material(s, sidewalk_mat())
			elif nm.contains("white"):
				var lane := StandardMaterial3D.new()
				lane.albedo_color = Color(0.68, 0.66, 0.60)
				lane.roughness = 0.88
				mi.set_surface_override_material(s, lane)


static func upgrade_vehicle(inst: Node3D) -> void:
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var orig := mi.mesh.surface_get_material(s)
			if not (orig is StandardMaterial3D):
				continue
			var std := orig as StandardMaterial3D
			var nm := orig.resource_name.to_lower()
			var mat := StandardMaterial3D.new()
			mat.albedo_color = std.albedo_color
			if nm.contains("window"):
				mat.albedo_color = Color(0.04, 0.06, 0.09)
				mat.roughness = 0.06
				mat.metallic = 0.55
			elif nm.contains("headlight") or nm.contains("whitelight"):
				mat.albedo_color = Color(1.0, 0.92, 0.72)
				mat.emission_enabled = true
				mat.emission = Color(1.0, 0.90, 0.65)
				mat.emission_energy_multiplier = 1.6
			elif nm.contains("taillight") or nm.contains("redlight"):
				mat.albedo_color = Color(0.95, 0.14, 0.12)
				mat.emission_enabled = true
				mat.emission = Color(1.0, 0.12, 0.10)
				mat.emission_energy_multiplier = 1.8
			elif nm.contains("bluelight"):
				mat.albedo_color = Color(0.18, 0.48, 1.0)
				mat.emission_enabled = true
				mat.emission = Color(0.2, 0.55, 1.0)
				mat.emission_energy_multiplier = 2.0
			elif nm.contains("black"):
				mat.roughness = 0.78
				mat.metallic = 0.1
			elif nm.contains("grey"):
				mat.roughness = 0.30
				mat.metallic = 0.75
			else:
				mat.roughness = 0.22
				mat.metallic = 0.32
			mi.set_surface_override_material(s, mat)


static func contact_shadow_disc(radius: float = 0.46) -> MeshInstance3D:
	var key := "shadow_disc_tex"
	var tex: ImageTexture
	if _tex_cache.has(key):
		tex = _tex_cache[key] as ImageTexture
	else:
		var sz := 64
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var c := float(sz) * 0.5
		for y in sz:
			for x in sz:
				var d := Vector2(float(x) - c, float(y) - c).length() / c
				var a := clampf(1.0 - d, 0.0, 1.0)
				a = a * a * 0.58
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
		tex = ImageTexture.create_from_image(img)
		_tex_cache[key] = tex

	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = tex
	mi.material_override = m
	mi.position.y = 0.025
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
