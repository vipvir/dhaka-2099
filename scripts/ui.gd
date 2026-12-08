class_name UI
extends RefCounted
## Small helpers that build the whole interface from code:
## fonts (Bengali + Latin), colours, labels, panels and buttons.

const BG := Color(0.055, 0.06, 0.075, 0.88)
const BG_SOFT := Color(0.1, 0.11, 0.13, 0.72)
const BORDER := Color(0.85, 0.55, 0.2, 0.55)
const ACCENT := Color(1.0, 0.72, 0.25)
const DANGER := Color(0.92, 0.28, 0.24)
const OK := Color(0.45, 0.85, 0.45)
const TEXT := Color(0.93, 0.94, 0.9)
const TEXT_DIM := Color(0.68, 0.7, 0.68)

static var _font: Font
static var _theme: Theme


static func font() -> Font:
	if _font != null:
		return _font
	var bengali: Font = null
	var latin: Font = null
	if ResourceLoader.exists("res://assets/fonts/bengali.ttf"):
		bengali = load("res://assets/fonts/bengali.ttf") as Font
	if ResourceLoader.exists("res://assets/fonts/latin.ttf"):
		latin = load("res://assets/fonts/latin.ttf") as Font
	if bengali is FontFile and latin is FontFile:
		var fb: Array[Font] = []
		fb.append(latin)
		(bengali as FontFile).fallbacks = fb
	if bengali != null:
		_font = bengali
	elif latin != null:
		_font = latin
	else:
		_font = ThemeDB.fallback_font
	return _font


static func style(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 8, border_width: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border.a > 0.0:
		sb.set_border_width_all(border_width)
		sb.border_color = border
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var th := Theme.new()
	th.default_font = font()
	th.default_font_size = 18

	th.set_stylebox("normal", "Button", style(Color(0.12, 0.13, 0.15, 0.9), Color(0.5, 0.52, 0.5, 0.5), 6))
	th.set_stylebox("hover", "Button", style(Color(0.22, 0.2, 0.14, 0.95), ACCENT, 6))
	th.set_stylebox("pressed", "Button", style(Color(0.35, 0.25, 0.1, 1.0), ACCENT, 6))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", TEXT)
	th.set_color("font_hover_color", "Button", Color(1, 0.95, 0.85))
	th.set_font_size("font_size", "Button", 19)

	th.set_color("font_color", "Label", TEXT)
	th.set_font("font", "Label", font())
	th.set_font_size("font_size", "Label", 18)

	th.set_stylebox("panel", "Panel", style(BG, BORDER, 8))
	th.set_stylebox("panel", "PanelContainer", style(BG, BORDER, 8))
	_theme = th
	return th


static func label(text: String, size: int = 18, color: Color = TEXT, alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = alignment
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel(bg: Color = BG, border: Color = BORDER, radius: int = 8) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", style(bg, border, radius))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func button(text: String, size: int = 19) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(260, 46)
	return b


static func place(c: Control, pos: Vector2, sz: Vector2) -> Control:
	c.position = pos
	c.size = sz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func fill_rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
