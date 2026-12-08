class_name Radar
extends Control
## Free Fire-style square satellite minimap showing streets, buildings, river, clues and enemies.

var player: Player = null
var enemies: Array = []
var clues: Array = []
var building_rects: Array = []
var road_lines: Array = []
var target: Vector3 = Vector3.ZERO
var has_target: bool = false
var radar_range: float = 76.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(152, 152)
	clip_contents = true


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var c := size * 0.5
	var r := minf(w, h) * 0.5

	# Urban green-grey satellite base
	draw_rect(Rect2(0, 0, w, h), Color(0.11, 0.16, 0.14, 0.86))

	if player != null and is_instance_valid(player):
		var yaw := player.rotation.y
		var scale_k := r / radar_range
		var ppos := player.global_position

		# River strip on East side (x > 132)
		var r_rel := (Vector3(175.0, 0, ppos.z) - ppos).rotated(Vector3.UP, -yaw)
		var rp := c + Vector2(r_rel.x, r_rel.z) * scale_k
		if rp.x < w + 40.0 and rp.x > -40.0:
			draw_circle(rp, 45.0 * scale_k, Color(0.12, 0.36, 0.52, 0.65))

		# Roads
		for g in road_lines:
			var coord := float(g)
			_draw_road(c, ppos, yaw, scale_k, Vector3(coord, 0, -125), Vector3(coord, 0, 125))
			_draw_road(c, ppos, yaw, scale_k, Vector3(-125, 0, coord), Vector3(125, 0, coord))

		# Buildings
		for rect in building_rects:
			var b := rect as Rect2
			var bc := Vector3(b.position.x + b.size.x * 0.5, 0, b.position.y + b.size.y * 0.5)
			var rel := (bc - ppos).rotated(Vector3.UP, -yaw)
			var mp := c + Vector2(rel.x, rel.z) * scale_k
			if absf(mp.x - c.x) < r and absf(mp.y - c.y) < r:
				var bsz := Vector2(maxf(3.0, b.size.x * scale_k), maxf(3.0, b.size.y * scale_k))
				draw_rect(Rect2(mp - bsz * 0.5, bsz), Color(0.24, 0.27, 0.28, 0.85))

		# Player FOV cone
		var cone := PackedVector2Array([c, c + Vector2(-24, -44), c + Vector2(24, -44)])
		draw_colored_polygon(cone, Color(0.85, 0.96, 1.0, 0.14))

		# Clues
		for n in clues:
			if not is_instance_valid(n) or bool(n.get("taken")):
				continue
			var node := n as Node3D
			var rel := (node.global_position - ppos).rotated(Vector3.UP, -yaw)
			var p := c + Vector2(rel.x, rel.z) * scale_k
			if Rect2(4, 4, w - 8, h - 8).has_point(p):
				draw_circle(p, 3.8, Color(1.0, 0.82, 0.25))
				draw_arc(p, 6.0, 0.0, TAU, 12, Color(1.0, 0.82, 0.25, 0.5), 1.2)

		# Enemies
		for e in enemies:
			if not is_instance_valid(e) or bool(e.get("dead")):
				continue
			var en := e as Node3D
			var rel := (en.global_position - ppos).rotated(Vector3.UP, -yaw)
			var p := c + Vector2(rel.x, rel.z) * scale_k
			if Rect2(4, 4, w - 8, h - 8).has_point(p):
				if bool(e.get("is_boss")):
					draw_circle(p, 5.2, Color(1.0, 0.16, 0.16))
					draw_arc(p, 7.6, 0.0, TAU, 14, Color(1.0, 0.4, 0.2, 0.7), 1.4)
				else:
					draw_circle(p, 3.0, Color(1.0, 0.28, 0.22))

		# Objective marker clamped to inner edge
		if has_target:
			var rel := (target - ppos).rotated(Vector3.UP, -yaw)
			var p := c + Vector2(rel.x, rel.z) * scale_k
			p.x = clampf(p.x, 7.0, w - 7.0)
			p.y = clampf(p.y, 7.0, h - 7.0)
			draw_circle(p, 4.2, Color(0.25, 0.88, 1.0))

	# Player chevron
	var tri := PackedVector2Array([
		c + Vector2(0, -7), c + Vector2(5, 5), c + Vector2(0, 2), c + Vector2(-5, 5)
	])
	draw_colored_polygon(tri, Color(0.35, 0.95, 1.0))

	# Crisp square frame
	draw_rect(Rect2(1, 1, w - 2, h - 2), Color(0.75, 0.82, 0.85, 0.6), false, 2.0)


func _draw_road(c: Vector2, ppos: Vector3, yaw: float, scale_k: float, a_w: Vector3, b_w: Vector3) -> void:
	var ra := (a_w - ppos).rotated(Vector3.UP, -yaw)
	var rb := (b_w - ppos).rotated(Vector3.UP, -yaw)
	draw_line(c + Vector2(ra.x, ra.z) * scale_k, c + Vector2(rb.x, rb.z) * scale_k, Color(0.34, 0.36, 0.38, 0.75), 4.5)
