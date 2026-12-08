class_name Weapons
extends RefCounted
## Weapon definitions and normalized 3D gun models (barrel along -Z, up +Y).

const ORDER := ["rifle", "smg", "shotgun", "sniper"]

const DATA := {
	"rifle": {
		"id": "rifle",
		"name_bn": "রাইফেল (AK-47)",
		"name_en": "ASSAULT RIFLE",
		"short": "AR",
		"model": "res://assets/models/weapons/Rifle.fbx",
		"length": 0.86,
		"damage": 25.0,
		"headshot": 2.3,
		"fire_delay": 0.10,
		"mag_size": 30,
		"start_reserve": 150,
		"max_reserve": 360,
		"reload_time": 1.65,
		"pellets": 1,
		"spread_hip": 1.05,
		"spread_aim": 0.32,
		"recoil_kick": 0.09,
		"ads_fov": 56.0,
		"auto": true,
		"sfx": "shot",
	},
	"smg": {
		"id": "smg",
		"name_bn": "এসএমজি (P90)",
		"name_en": "SMG P90",
		"short": "SMG",
		"model": "res://assets/models/weapons/P90.fbx",
		"length": 0.62,
		"damage": 17.0,
		"headshot": 2.0,
		"fire_delay": 0.068,
		"mag_size": 50,
		"start_reserve": 200,
		"max_reserve": 450,
		"reload_time": 1.5,
		"pellets": 1,
		"spread_hip": 1.45,
		"spread_aim": 0.55,
		"recoil_kick": 0.06,
		"ads_fov": 60.0,
		"auto": true,
		"sfx": "shot",
	},
	"shotgun": {
		"id": "shotgun",
		"name_bn": "শটগান",
		"name_en": "COMBAT SHOTGUN",
		"short": "SG",
		"model": "res://assets/models/weapons/Shotgun.fbx",
		"length": 0.84,
		"damage": 16.0,
		"headshot": 1.75,
		"fire_delay": 0.72,
		"mag_size": 8,
		"start_reserve": 40,
		"max_reserve": 96,
		"reload_time": 1.9,
		"pellets": 7,
		"spread_hip": 5.2,
		"spread_aim": 3.4,
		"recoil_kick": 0.24,
		"ads_fov": 62.0,
		"auto": false,
		"sfx": "shot",
	},
	"sniper": {
		"id": "sniper",
		"name_bn": "স্নাইপার",
		"name_en": "SNIPER RIFLE",
		"short": "SR",
		"model": "res://assets/models/weapons/SniperRifle.fbx",
		"length": 1.05,
		"damage": 90.0,
		"headshot": 2.6,
		"fire_delay": 1.0,
		"mag_size": 5,
		"start_reserve": 25,
		"max_reserve": 60,
		"reload_time": 2.1,
		"pellets": 1,
		"spread_hip": 2.4,
		"spread_aim": 0.12,
		"recoil_kick": 0.34,
		"ads_fov": 34.0,
		"auto": false,
		"sfx": "shot",
	},
}


static func get_spec(kind: String) -> Dictionary:
	return DATA.get(kind, DATA["rifle"]) as Dictionary


static func display_name(kind: String, lang: String = "bn") -> String:
	var spec := get_spec(kind)
	if lang == "en":
		return str(spec.get("name_en", kind.to_upper()))
	return str(spec.get("name_bn", kind.to_upper()))


static func create_model(kind: String) -> Node3D:
	var spec := get_spec(kind)
	var root := Node3D.new()
	root.name = "Weapon_" + kind
	var path := str(spec.get("model", ""))
	var target_len := float(spec.get("length", 0.84))

	if not path.is_empty() and ResourceLoader.exists(path):
		var res := load(path)
		if res is PackedScene:
			var inst := (res as PackedScene).instantiate()
			var src_mesh: MeshInstance3D = null
			for n in inst.find_children("*", "MeshInstance3D", true, false):
				var candidate := n as MeshInstance3D
				if candidate != null and candidate.mesh != null:
					src_mesh = candidate
					break
			if src_mesh != null:
				var mi := MeshInstance3D.new()
				mi.mesh = src_mesh.mesh
				_apply_weapon_materials(mi, kind)
				var aabb := mi.mesh.get_aabb()
				var longest := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
				var s := target_len / maxf(longest, 0.001)
				mi.scale = Vector3.ONE * s
				# Weapon FBX meshes have barrel along +Y; rotate -90 deg X so +Y -> -Z (forward).
				var b := Basis(Vector3.RIGHT, -PI * 0.5)
				if kind in ["rifle", "sniper"]:
					# Keep sights upright (+Y) with barrel along -Z
					b = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, PI)
				mi.transform = Transform3D(b.scaled(Vector3.ONE * s), Vector3.ZERO)
				# Shift so grip/receiver sits at (0,0,0) and barrel extends along -Z
				var center := aabb.position + aabb.size * 0.5
				var local_center := mi.transform * center
				mi.position = Vector3(-local_center.x, -local_center.y + 0.03, -local_center.z - target_len * 0.16)
				root.add_child(mi)

				var muzzle := Marker3D.new()
				muzzle.name = "Muzzle"
				muzzle.position = Vector3(0.0, 0.04, -target_len * 0.66)
				root.add_child(muzzle)
				inst.free()
				return root
			inst.free()

	# Procedural fallback
	var metal := Color(0.11, 0.12, 0.13)
	var wood := Color(0.28, 0.18, 0.1)
	_box(root, Vector3(0.06, 0.11, 0.34), Vector3(0, 0.02, -0.14), metal)
	_box(root, Vector3(0.05, 0.1, 0.24), Vector3(0, -0.02, 0.14), wood)
	_box(root, Vector3(0.028, 0.028, 0.36), Vector3(0, 0.04, -0.46), metal)
	var m := Marker3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.04, -0.66)
	root.add_child(m)
	return root


static func _apply_weapon_materials(mi: MeshInstance3D, kind: String) -> void:
	if mi.mesh == null:
		return
	for s in mi.mesh.get_surface_count():
		var orig := mi.mesh.surface_get_material(s)
		var nm := (orig.resource_name if orig != null else "").to_lower()
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.45
		mat.metallic = 0.25
		if nm.contains("lightwood"):
			mat.albedo_color = Color(0.56, 0.35, 0.17)
			mat.roughness = 0.75
			mat.metallic = 0.0
		elif nm.contains("darkwood") or nm.contains("wood"):
			mat.albedo_color = Color(0.32, 0.18, 0.09)
			mat.roughness = 0.78
			mat.metallic = 0.0
		elif nm.contains("black") or nm.contains("trigger") or nm.contains("magazine"):
			mat.albedo_color = Color(0.10, 0.10, 0.12)
			mat.roughness = 0.5
			mat.metallic = 0.35
		elif nm.contains("barrel") or nm.contains("darkmetal"):
			mat.albedo_color = Color(0.20, 0.21, 0.24)
			mat.roughness = 0.32
			mat.metallic = 0.78
		elif nm.contains("metal"):
			mat.albedo_color = Color(0.34, 0.36, 0.40)
			mat.roughness = 0.30
			mat.metallic = 0.80
		elif nm.contains("green"):
			mat.albedo_color = Color(0.22, 0.28, 0.18)
			mat.roughness = 0.65
			mat.metallic = 0.1
		elif nm.contains("red"):
			mat.albedo_color = Color(0.72, 0.15, 0.12)
		elif nm.contains("yellow") or nm.contains("orange"):
			mat.albedo_color = Color(0.78, 0.56, 0.18)
			mat.metallic = 0.6
		elif kind == "smg":
			if s == 0:
				mat.albedo_color = Color(0.12, 0.13, 0.15)
				mat.metallic = 0.3
			elif s == 1:
				mat.albedo_color = Color(0.26, 0.28, 0.30)
				mat.metallic = 0.65
			else:
				mat.albedo_color = Color(0.18, 0.22, 0.20)
		else:
			mat.albedo_color = Color(0.18, 0.19, 0.21)
		mi.set_surface_override_material(s, mat)


static func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.5
	m.metallic = 0.4
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
