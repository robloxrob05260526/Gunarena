class_name UiKit
## Shared look, taken from the Gray-arena lobby: near-black slate panels with
## thin edges, square corners, a green accent for the selected tab and the
## deploy button, muted grey-green secondary text, big touch targets.

const ACCENT := Color("36dc94")
const ACCENT_DARK := Color("24be78")
const INK := Color("eceee8")
const MUT := Color("8d958f")
const BG := Color("0b1316")
const PANEL := Color(0.086, 0.11, 0.125, 0.92)
const SLOT := Color("161d21")
const EDGE := Color("2b3238")
const LINE := Color(1, 1, 1, 0.075)


static func box(bg: Color, border: Color = EDGE, width := 1, radius := 2, pad := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.5
	s.content_margin_bottom = pad * 0.5
	return s


## Kept for older callers.
static func _box(bg: Color, border: Color) -> StyleBoxFlat:
	return box(bg, border, 1, 2, 22.0)


static func _style_button(b: Button, normal: StyleBox, hover: StyleBox, pressed: StyleBox, font: Color, font_down: Color) -> void:
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", box(Color(0.08, 0.09, 0.1, 0.6), Color(1, 1, 1, 0.05), 1, 2, 22.0))
	b.add_theme_color_override("font_color", font)
	b.add_theme_color_override("font_hover_color", font)
	b.add_theme_color_override("font_focus_color", font)
	b.add_theme_color_override("font_pressed_color", font_down)
	b.add_theme_color_override("font_hover_pressed_color", font_down)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))


## Secondary button: slate with a thin edge.
static func button(text: String, min_w := 420.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 84)
	b.add_theme_font_size_override("font_size", 30)
	_style_button(b, box(Color("17191b"), EDGE, 1, 2, 22.0), box(Color("1d2124"), Color("4a4d50"), 1, 2, 22.0),
		box(Color("101214"), ACCENT, 1, 2, 22.0), INK, INK)
	b.pressed.connect(func(): Sfx.play("ui_click", -6.0))
	return b


## Primary button: solid green with dark text (the deploy button).
static func primary(text: String, min_w := 420.0) -> Button:
	var b := button(text, min_w)
	_style_button(b, box(ACCENT, ACCENT, 1, 2, 22.0), box(ACCENT.lightened(0.08), ACCENT.lightened(0.08), 1, 2, 22.0),
		box(ACCENT_DARK, ACCENT_DARK, 1, 2, 22.0), Color("0a2418"), Color("0a2418"))
	return b


## Outline button in the accent colour (market "buy").
static func outline(text: String, min_w := 160.0) -> Button:
	var b := button(text, min_w)
	_style_button(b, box(Color(0.21, 0.86, 0.58, 0.08), Color(0.21, 0.86, 0.58, 0.7), 1, 2, 16.0),
		box(Color(0.21, 0.86, 0.58, 0.18), ACCENT, 1, 2, 16.0), box(ACCENT_DARK, ACCENT_DARK, 1, 2, 16.0), ACCENT, Color("0a2418"))
	return b


## Text tab with a green underline when selected.
static func tab(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 76)
	b.add_theme_font_size_override("font_size", 32)
	var off := StyleBoxEmpty.new()
	off.content_margin_left = 26
	off.content_margin_right = 26
	var on := StyleBoxFlat.new()
	on.bg_color = Color(0.21, 0.86, 0.58, 0.06)
	on.border_color = ACCENT
	on.border_width_bottom = 4
	on.content_margin_left = 26
	on.content_margin_right = 26
	_style_button(b, off, off, on, MUT, INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.pressed.connect(func(): Sfx.play("ui_click", -6.0))
	return b


static func panel(pad := 24.0) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(PANEL, EDGE, 1, 2)
	s.set_content_margin_all(pad)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 12
	p.add_theme_stylebox_override("panel", s)
	return p


static func label(text: String, size := 28, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func num_font() -> Font:
	return load("res://assets/fonts/Rajdhani-Bold.ttf")


## "1.2K" / "39.7K" / "1.2M", as the lobby shows values.
static func short_money(v: int) -> String:
	if v >= 1000000:
		return "%.1fM" % (v / 1000000.0)
	if v >= 1000:
		return "%.1fK" % (v / 1000.0)
	return str(v)
