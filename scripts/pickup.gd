class_name Pickup
extends Area3D
## Supply / weapon drops: ammo, health, armor, and weapon crates (smg/shotgun/sniper).

signal picked_up(kind: String)

var kind: String = "ammo"
var amount: int = 40
var _t: float = 0.0
var _spin: Node3D


func _ready() -> void:
	collision_layer = Globals.LAYER_INTERACT
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	add_to_group("pickup")
	_build()


func _build() -> void:
	_spin = Node3D.new()
	add_child(_spin)

	if kind in ["smg", "shotgun", "sniper", "rifle"]:
		var base := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.9, 0.12, 0.45)
		base.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.12, 0.14, 0.12)
		mat.emission_enabled = true
		mat.emission = Color(0.25, 0.85, 1.0)
		mat.emission_energy_multiplier = 1.2
		base.material_override = mat
		base.position.y = 0.14
		_spin.add_child(base)

		var gun := Weapons.create_model(kind)
		gun.position = Vector3(0.0, 0.48, 0.18)
		gun.scale = Vector3.ONE * 0.95
		_spin.add_child(gun)

		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.55
		tm.outer_radius = 0.62
		tm.rings = 18
		ring.mesh = tm
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.albedo_color = Color(0.3, 0.9, 1.0, 0.7)
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.material_override = rmat
		ring.rotation_degrees.x = 90.0
		ring.position.y = 0.12
		_spin.add_child(ring)

		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.1, 1.0, 1.1)
		cs.shape = shape
		cs.position.y = 0.45
		add_child(cs)
		return

	var color := Color(0.95, 0.75, 0.2)
	var glow := Color(1.0, 0.7, 0.2)
	if kind == "health":
		color = Color(0.85, 0.25, 0.25)
		glow = Color(1.0, 0.3, 0.3)
	elif kind == "armor":
		color = Color(0.3, 0.6, 0.95)
		glow = Color(0.3, 0.6, 1.0)

	var box := MeshInstance3D.new()
	var bm2 := BoxMesh.new()
	bm2.size = Vector3(0.38, 0.26, 0.38) if kind == "ammo" else Vector3(0.34, 0.34, 0.22)
	box.mesh = bm2
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = glow
	m.emission_energy_multiplier = 1.4
	m.roughness = 0.5
	box.material_override = m
	box.position.y = 0.35
	_spin.add_child(box)

	var cs2 := CollisionShape3D.new()
	var shape2 := BoxShape3D.new()
	shape2.size = Vector3(0.85, 0.85, 0.85)
	cs2.shape = shape2
	cs2.position.y = 0.35
	add_child(cs2)


func _process(delta: float) -> void:
	_t += delta
	if _spin != null:
		_spin.rotation.y += delta * 1.8
		_spin.position.y = sin(_t * 3.0) * 0.06


func _on_body_entered(body: Node3D) -> void:
	if not (body is Player):
		return
	var p := body as Player
	if kind == "ammo":
		p.add_ammo(amount)
	elif kind == "health":
		p.heal(amount)
	elif kind == "armor":
		p.add_armor(amount)
	elif kind in ["smg", "shotgun", "sniper", "rifle"]:
		p.give_weapon(kind)
	if Audio:
		Audio.play_ui("pickup", -5.0)
	picked_up.emit(kind)
	queue_free()
