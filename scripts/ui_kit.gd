class_name UiKit
## Shared look for menus: dark glass panels, amber accent, big touch targets.

const ACCENT := Color(0.95, 0.72, 0.25)
const INK := Color(0.96, 0.96, 0.94)


static func button(text: String, min_w := 420.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 84)
	b.add_theme_font_size_override("font_size", 32)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", Color(0.08, 0.08, 0.08))
	b.add_theme_color_override("font_pressed_color", Color(0.08, 0.08, 0.08))
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_stylebox_override("normal", _box(Color(0.08, 0.09, 0.1, 0.78), Color(1, 1, 1, 0.12)))
	b.add_theme_stylebox_override("hover", _box(ACCENT, ACCENT))
	b.add_theme_stylebox_override("pressed", _box(ACCENT.darkened(0.15), ACCENT))
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), ACCENT))
	b.mouse_entered.connect(func(): Sfx.play("ui_hover", -10.0))
	b.pressed.connect(func(): Sfx.play("ui_click", -6.0))
	return b


static func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.content_margin_left = 28
	s.content_margin_right = 28
	return s


static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.07, 0.08, 0.9)
	s.border_color = Color(1, 1, 1, 0.1)
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(36)
	p.add_theme_stylebox_override("panel", s)
	return p


static func label(text: String, size := 28, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
