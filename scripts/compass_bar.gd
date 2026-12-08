class_name CompassBar
extends Control
## Free Fire / PUBG-style scrolling horizontal degree compass bar (N, NE, E, ...).

var yaw: float = 0.0
var target_bearing: float = 0.0
var has_target: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(440, 34)


func _draw() -> void:
	var w := size.x
	var cx := w * 0.5
	var px_per_deg := 2.6

	# Subtle dark gradient strip
	draw_rect(Rect2(0, 0, w, 28), Color(0.04, 0.06, 0.08, 0.45))
	# Center bearing needle
	draw_line(Vector2(cx, 0), Vector2(cx, 8), UI.ACCENT, 2.0)

	# Player yaw in Godot: 0 = facing North (-Z), turning right decreases yaw -> bearing increases
	var heading_deg := fposmod(-rad_to_deg(yaw), 360.0)
	var f := UI.font()
	var labels := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}

	for deg_step in 24:
		var d := deg_step * 15
		var diff := fmod(float(d) - heading_deg + 540.0, 360.0) - 180.0
		var x := cx + diff * px_per_deg
		if x < 14.0 or x > w - 14.0:
			continue
		var alpha := clampf(1.0 - absf(x - cx) / (cx * 0.95), 0.15, 0.95)
		if labels.has(d):
			var txt: String = labels[d]
			draw_line(Vector2(x, 2), Vector2(x, 8), Color(1, 1, 1, alpha * 0.8), 1.5)
			var sz := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
			draw_string(f, Vector2(x - sz.x * 0.5, 23), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.96, 0.86, alpha))
		else:
			draw_line(Vector2(x, 3), Vector2(x, 7), Color(0.85, 0.9, 0.95, alpha * 0.55), 1.0)
			var txt2 := str(d)
			var sz2 := f.get_string_size(txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
			draw_string(f, Vector2(x - sz2.x * 0.5, 21), txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.9, 0.95, alpha * 0.8))

	if has_target:
		var tdiff := fmod(target_bearing - heading_deg + 540.0, 360.0) - 180.0
		var tx := clampf(cx + tdiff * px_per_deg, 12.0, w - 12.0)
		var tri := PackedVector2Array([
			Vector2(tx, 26), Vector2(tx - 5, 33), Vector2(tx + 5, 33)
		])
		draw_colored_polygon(tri, UI.ACCENT)
