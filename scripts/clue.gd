class_name Clue
extends Area3D
## A collectable story clue: glowing tablet, light beam and a gentle spin.

signal collected(clue)

var index: int = 0
var taken: bool = false
var _visual: Node3D


func _ready() -> void:
	collision_layer = Globals.LAYER_INTERACT
	collision_mask = 0
	monitoring = false
	add_to_group("clue")
	_build()


func _build() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	var tablet := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 0.34, 0.06)
	tablet.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.82, 0.35)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.2)
	mat.emission_energy_multiplier = 2.4
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tablet.material_override = mat
	_visual.add_child(tablet)

	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.45
	cm.height = 7.0
	cm.radial_segments = 12
	beam.mesh = cm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.75, 0.25, 0.16)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.7, 0.25)
	bmat.emission_energy_multiplier = 2.0
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = bmat
	beam.position.y = 3.2
	_visual.add_child(beam)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.62
	tm.rings = 20
	ring.mesh = tm
	ring.material_override = bmat
	ring.rotation_degrees.x = 90.0
	_visual.add_child(ring)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.3)
	light.light_energy = 1.2
	light.omni_range = 6.0
	_visual.add_child(light)


func _process(delta: float) -> void:
	if _visual == null or taken:
		return
	_visual.rotation.y += delta * 1.4
	_visual.position.y = sin(Time.get_ticks_msec() * 0.002 + index) * 0.08


func collect() -> void:
	if taken:
		return
	taken = true
	collected.emit(self)
	var tw := create_tween()
	tw.set_parallel(true)
	if _visual != null:
		tw.tween_property(_visual, "scale", Vector3.ZERO, 0.35)
		tw.tween_property(_visual, "position:y", 1.2, 0.35)
	else:
		tw.tween_property(self, "scale", Vector3(0.01, 0.01, 0.01), 0.35)
	tw.chain().tween_callback(queue_free)
