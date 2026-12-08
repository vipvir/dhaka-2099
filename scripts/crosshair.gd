class_name Crosshair
extends Control
## Dynamic crosshair + hit marker.

var spread: float = 6.0
var hit_t: float = 0.0
var headshot: bool = false
var aiming: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if hit_t > 0.0:
		hit_t = maxf(0.0, hit_t - delta)
	queue_redraw()


func mark_hit(head: bool) -> void:
	hit_t = 0.18
	headshot = head


func _draw() -> void:
	var c := size * 0.5
	var col := Color(0.95, 0.96, 0.9, 0.9)
	var gap: float = 5.0 + spread * 4.0
	var ln: float = 8.0
	draw_line(c + Vector2(-gap - ln, 0), c + Vector2(-gap, 0), col, 2.0, true)
	draw_line(c + Vector2(gap, 0), c + Vector2(gap + ln, 0), col, 2.0, true)
	draw_line(c + Vector2(0, -gap - ln), c + Vector2(0, -gap), col, 2.0, true)
	draw_line(c + Vector2(0, gap), c + Vector2(0, gap + ln), col, 2.0, true)
	draw_circle(c, 1.6, col)

	if aiming:
		draw_arc(c, gap + 4.0, 0.0, TAU, 24, Color(1.0, 0.75, 0.3, 0.35), 1.0, true)

	if hit_t > 0.0:
		var hc := Color(1.0, 0.85, 0.35) if headshot else Color(1.0, 0.35, 0.3)
		hc.a = clampf(hit_t / 0.18, 0.0, 1.0)
		var d: float = 11.0
		for a in [0.785, 2.356, 3.927, 5.498]:
			var dir := Vector2(cos(a), sin(a))
			draw_line(c + dir * 5.0, c + dir * (5.0 + d), hc, 2.5, true)
