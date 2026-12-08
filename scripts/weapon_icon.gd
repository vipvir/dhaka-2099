class_name WeaponIcon
extends Control
## Draws crisp Free Fire-style white silhouette icons for each weapon type.

var kind: String = "rifle":
	set(v):
		kind = v
		queue_redraw()

var active_slot: bool = true:
	set(v):
		active_slot = v
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(96, 32)


func _draw() -> void:
	var c := Color(1.0, 1.0, 1.0, 0.95 if active_slot else 0.55)
	var s := Vector2(size.x / 100.0, size.y / 34.0)
	match kind:
		"shotgun":
			# Pump shotgun silhouette
			draw_colored_polygon(_pts([[6,14],[30,11],[88,11],[88,15],[62,15],[60,18],[42,18],[36,24],[28,24],[31,17],[10,22]], s), c)
			draw_rect(Rect2(44 * s.x, 16 * s.y, 20 * s.x, 4 * s.y), c)
		"smg":
			# P90 compact silhouette
			draw_colored_polygon(_pts([[14,12],[74,10],[86,13],[86,16],[72,17],[66,24],[58,24],[56,18],[32,18],[28,24],[18,24],[14,18]], s), c)
		"sniper":
			# Long sniper + scope silhouette
			draw_colored_polygon(_pts([[6,16],[26,13],[94,13],[94,16],[56,16],[54,22],[46,22],[44,17],[30,17],[26,23],[16,23],[10,23]], s), c)
			draw_rect(Rect2(34 * s.x, 7 * s.y, 26 * s.x, 5 * s.y), c)
		_:
			# AK-47 / Rifle silhouette
			draw_colored_polygon(_pts([[6,15],[26,12],[66,12],[66,10],[72,10],[72,12],[90,12],[90,15],[64,15],[58,26],[51,25],[53,17],[38,17],[34,24],[27,24],[30,17],[10,23]], s), c)


func _pts(arr: Array, s: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		out.append(Vector2(float(p[0]) * s.x, float(p[1]) * s.y))
	return out
