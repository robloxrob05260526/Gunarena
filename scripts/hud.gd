extends CanvasLayer
class_name Hud
## In-game interface: compass, objective, health, ammo, crosshair, hit
## markers, damage direction, kill feed, extraction bar, scope, pause menu.

const ACCENT := Color(0.95, 0.72, 0.25)
const RED := Color(0.92, 0.27, 0.22)
const INK := Color(0.96, 0.96, 0.94)
const DIM := Color(0.96, 0.96, 0.94, 0.55)

var m: Match
var num_font: Font
var root: Control
var draw_layer: Control
var objective_lbl: Label
var ammo_lbl: Label
var reserve_lbl: Label
var weapon_lbl: Label
var prompt_lbl: Label
var banner_box: VBoxContainer
var banner_title: Label
var banner_sub: Label
var feed: VBoxContainer
var loading: ColorRect
var pause_panel: Control
var scope: ColorRect
var vignette: ColorRect

var _hit_t := 0.0
var _hit_kill := false
var _hit_head := false
var _dmg: Array = []   # [angle, life]
var _extract := -1.0
var _extract_secs := 0.0
var _hit_scale := 1.0
var _banner_t := 0.0


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	num_font = load("res://assets/fonts/Rajdhani-Bold.ttf")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_overlays()
	draw_layer = Control.new()
	draw_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw_layer.draw.connect(_draw_hud)
	root.add_child(draw_layer)
	objective_lbl = _label(30, ACCENT, Vector2(40, 96))
	ammo_lbl = _label(84, INK, Vector2.ZERO, num_font)
	reserve_lbl = _label(36, DIM, Vector2.ZERO, num_font)
	weapon_lbl = _label(24, DIM, Vector2.ZERO)
	prompt_lbl = _label(30, INK, Vector2.ZERO)
	# ammo block: bottom-right on PC, top-right on phones (thumb buttons live bottom-right)
	var ammo_box := VBoxContainer.new()
	ammo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_box.alignment = BoxContainer.ALIGNMENT_END
	ammo_box.add_theme_constant_override("separation", -10)
	ammo_box.anchor_left = 1.0
	ammo_box.anchor_right = 1.0
	ammo_box.anchor_top = 0.0 if Game.is_touch else 1.0
	ammo_box.anchor_bottom = ammo_box.anchor_top
	ammo_box.offset_left = -420
	ammo_box.offset_right = -40
	ammo_box.offset_top = 100.0 if Game.is_touch else -190.0
	ammo_box.offset_bottom = 290.0 if Game.is_touch else -30.0
	root.add_child(ammo_box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l in [weapon_lbl, ammo_lbl, reserve_lbl]:
		l.get_parent().remove_child(l)
		l.position = Vector2.ZERO
	weapon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_box.add_child(weapon_lbl)
	ammo_box.add_child(row)
	row.add_child(ammo_lbl)
	reserve_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(reserve_lbl)
	prompt_lbl.set_anchors_preset(Control.PRESET_CENTER)
	prompt_lbl.position.y += 110
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner_box = VBoxContainer.new()
	banner_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner_box.position.y = 190
	banner_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner_box)
	banner_title = _label(56, INK, Vector2.ZERO, null, banner_box)
	banner_sub = _label(28, ACCENT, Vector2.ZERO, null, banner_box)
	for l in [banner_title, banner_sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	feed = VBoxContainer.new()
	feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	feed.position = Vector2(-460, 110)
	feed.custom_minimum_size = Vector2(420, 0)
	feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(feed)
	_build_loading()
	_build_pause()


func _label(size: int, color: Color, pos: Vector2, font: Font = null, parent: Node = null) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	if font:
		l.add_theme_font_override("font", font)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else root).add_child(l)
	return l


func _build_overlays() -> void:
	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := Shader.new()
	vs.code = """shader_type canvas_item;
uniform float amount = 0.0;
void fragment() {
	vec2 d = UV - 0.5;
	float v = smoothstep(0.25, 0.75, length(d * vec2(1.4, 1.0)));
	COLOR = vec4(0.55, 0.0, 0.0, v * amount);
}"""
	var vm := ShaderMaterial.new()
	vm.shader = vs
	vignette.material = vm
	root.add_child(vignette)
	scope = ColorRect.new()
	scope.set_anchors_preset(Control.PRESET_FULL_RECT)
	scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ss := Shader.new()
	ss.code = """shader_type canvas_item;
uniform vec2 aspect = vec2(1.777, 1.0);
void fragment() {
	vec2 p = (UV - 0.5) * aspect;
	float r = length(p);
	float ring = smoothstep(0.43, 0.445, r);
	float line = (abs(p.x) < 0.0012 && abs(p.y) > 0.02) || (abs(p.y) < 0.0012 && abs(p.x) > 0.02) ? 0.9 : 0.0;
	float thick = (abs(p.x) < 0.004 && abs(p.y) > 0.25) || (abs(p.y) < 0.004 && abs(p.x) > 0.25) ? 1.0 : 0.0;
	float dot = smoothstep(0.004, 0.002, r);
	float a = max(ring, max(max(line, thick), dot) * (1.0 - ring));
	vec3 c = mix(vec3(0.0), vec3(0.85, 0.1, 0.05), dot * (1.0 - ring));
	COLOR = vec4(c, a);
}"""
	var sm := ShaderMaterial.new()
	sm.shader = ss
	scope.material = sm
	scope.visible = false
	root.add_child(scope)


func _build_loading() -> void:
	loading = ColorRect.new()
	loading.color = Color(0.04, 0.05, 0.06)
	loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(loading)
	var l := _label(40, INK, Vector2.ZERO, null, loading)
	l.text = "部署中…"
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BOTH


func _build_pause() -> void:
	pause_panel = ColorRect.new()
	(pause_panel as ColorRect).color = Color(0, 0, 0, 0.6)
	pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_panel.visible = false
	root.add_child(pause_panel)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 18)
	pause_panel.add_child(box)
	var t := _label(56, INK, Vector2.ZERO, null, box)
	t.text = "暫停"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for b in [["繼續行動", func(): m.set_paused(false)], ["放棄行動", func(): m.quit_to_menu()]]:
		var btn := UiKit.button(b[0])
		btn.pressed.connect(b[1])
		box.add_child(btn)


func bind(p_match: Match) -> void:
	m = p_match
	m.player.damaged.connect(func(a, amt): _dmg.append([a, 1.2]))
	m.player.weapons.hit_confirmed.connect(func(head, killed):
		_hit_t = 0.3 if killed else 0.16
		_hit_scale = 1.8 if killed else 1.3
		_hit_kill = killed
		_hit_head = head
		Sfx.play("kill" if killed else ("headshot" if head else "hitmarker"), -4.0))


func show_loading(on: bool) -> void:
	loading.visible = on


func show_pause(on: bool) -> void:
	pause_panel.visible = on


func set_objective(t: String) -> void:
	objective_lbl.text = "◆ " + t


func set_extract(p: float, secs: float) -> void:
	_extract = p
	_extract_secs = secs


static func money(v: int) -> String:
	var s := str(v)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


func banner(title: String, sub: String) -> void:
	banner_title.text = title
	banner_sub.text = sub
	_banner_t = 3.5


func kill_feed(text: String, color: Color = INK) -> void:
	var l := _label(28, color, Vector2.ZERO, null, feed)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var t := create_tween()
	t.tween_interval(3.5)
	t.tween_property(l, "modulate:a", 0.0, 0.6)
	t.tween_callback(l.queue_free)
	while feed.get_child_count() > 5:
		feed.get_child(0).free()


func _process(delta: float) -> void:
	_banner_t -= delta
	banner_box.modulate.a = clampf(_banner_t, 0.0, 1.0)
	if m == null or m.player == null:
		return
	var p := m.player
	var w := p.weapons
	_hit_t -= delta
	_hit_scale = lerpf(_hit_scale, 1.0, minf(1.0, delta * 14.0))
	for d in _dmg:
		d[1] -= delta
	_dmg = _dmg.filter(func(d): return d[1] > 0.0)
	var s: Dictionary = w.slot()
	ammo_lbl.text = str(s.ammo)
	ammo_lbl.add_theme_color_override("font_color", RED if s.ammo <= int(w.def().mag * 0.25) else INK)
	reserve_lbl.text = "/ %d" % s.reserve
	var am: Dictionary = Items.DEF[Items.ammo_key(s.cal, clampi(s.lv, 1, 6))]
	weapon_lbl.text = "%s  ·  %s  ·  %s" % [w.def().name, w.mode_name(), am.sn]
	weapon_lbl.add_theme_color_override("font_color", Items.RARITY_COLORS[am.r].lightened(0.25))
	var prompt := ""
	if p.ui_open:
		prompt = ""
	elif p.interact_target and is_instance_valid(p.interact_target):
		prompt = ("" if Game.is_touch else "[F] ") + p.interact_target.prompt
	elif p.healing > 0.0:
		prompt = "治療中… %.1f" % p.healing
	elif w.is_reloading():
		prompt = "換彈中"
	prompt_lbl.text = prompt
	(vignette.material as ShaderMaterial).set_shader_parameter("amount", clampf((55.0 - p.hp) / 55.0, 0.0, 0.85))
	var vs := get_viewport().get_visible_rect().size
	(scope.material as ShaderMaterial).set_shader_parameter("aspect", Vector2(vs.x / vs.y, 1.0))
	scope.visible = w.has_scope() and w.ads > 0.92
	draw_layer.queue_redraw()


func _draw_hud() -> void:
	if m == null or m.player == null:
		return
	var c := draw_layer
	var size := c.size
	var center := size * 0.5
	var p := m.player
	var w := p.weapons
	# crosshair
	if w.ads < 0.5 and not p.dead and not p.sprinting:
		var spread := w.current_spread()
		var gap := 6.0 + spread * size.y / p.camera.fov * 0.5
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			c.draw_line(center + dir * gap, center + dir * (gap + 12.0), Color(1, 1, 1, 0.85), 2.5)
		c.draw_circle(center, 2.0, Color(1, 1, 1, 0.9))
	elif w.ads >= 0.5 and not w.has_scope():
		c.draw_circle(center, 3.0, RED)
	# hit marker: pops on each hit, red X on a kill, gold on a headshot
	if _hit_t > 0.0:
		var col := RED if _hit_kill else (ACCENT if _hit_head else INK)
		col.a = clampf(_hit_t * 6.0, 0.0, 1.0)
		var r := 9.0 * _hit_scale
		var len := (16.0 if _hit_kill else 11.0) * _hit_scale
		for dv in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			c.draw_line(center + dv * r, center + dv * (r + len), Color(0, 0, 0, col.a * 0.5), 6.0)
			c.draw_line(center + dv * r, center + dv * (r + len), col, 3.5 if _hit_kill else 2.5)
	# damage direction
	for d in _dmg:
		var a: float = d[0]
		var alpha: float = clampf(d[1], 0.0, 1.0)
		var dir := Vector2(sin(a), -cos(a))
		var base := center + dir * 170.0
		var perp := Vector2(-dir.y, dir.x)
		c.draw_colored_polygon(PackedVector2Array([base + dir * 26.0, base + perp * 34.0, base - perp * 34.0]), Color(RED, 0.75 * alpha))
	_draw_compass(c, size)
	_draw_vitals(c, size)
	_draw_waypoints(c, size)
	if _extract >= 0.0:
		var bw := 520.0
		var r := Rect2(center.x - bw * 0.5, 190, bw, 14)
		c.draw_rect(r, Color(0, 0, 0, 0.5))
		c.draw_rect(Rect2(r.position, Vector2(bw * clampf(_extract, 0, 1), r.size.y)), ACCENT)
		c.draw_string(get_theme_default_font(), Vector2(center.x - bw * 0.5, 180), "撤離中　%.1f 秒" % maxf(_extract_secs, 0.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)
	# raid clock and backpack
	var tl := maxf(m.time_left, 0.0)
	c.draw_string(num_font, Vector2(center.x - 60, 112), "%02d:%02d" % [int(tl) / 60, int(tl) % 60], HORIZONTAL_ALIGNMENT_CENTER, 120, 32, RED if tl < 120.0 else INK)
	var bag := "背包 ¥%s　%d/%d 格" % [money(Items.grid_value(p.pack)), Items.grid_cells(p.pack), p.pack.w * p.pack.h]
	c.draw_string(get_theme_default_font(), Vector2(40, 182), bag, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)
	# stamina
	if p.stamina < 99.0:
		c.draw_rect(Rect2(center.x - 60, size.y - 30, 120 * p.stamina / 100.0, 4), Color(1, 1, 1, 0.6))


func get_theme_default_font() -> Font:
	return draw_layer.get_theme_default_font()


func _draw_compass(c: Control, size: Vector2) -> void:
	var w := 640.0
	var x0 := size.x * 0.5 - w * 0.5
	var y := 34.0
	c.draw_rect(Rect2(x0, y - 4, w, 44), Color(0, 0, 0, 0.35))
	var yaw := fposmod(-rad_to_deg(m.player.rotation.y), 360.0)
	var px_per_deg := w / 120.0
	var names := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
	for deg in range(0, 360, 15):
		var dd := wrapf(deg - yaw, -180.0, 180.0)
		if absf(dd) > 60.0:
			continue
		var x := size.x * 0.5 + dd * px_per_deg
		if names.has(deg):
			c.draw_string(num_font, Vector2(x - 14, y + 30), names[deg], HORIZONTAL_ALIGNMENT_CENTER, 28, 26, ACCENT if deg == 0 else INK)
		else:
			c.draw_line(Vector2(x, y + 4), Vector2(x, y + 14), DIM, 2.0)
	for wp in m.objective_points():
		var to: Vector3 = wp[0] - m.player.global_position
		var bearing := fposmod(rad_to_deg(atan2(to.x, -to.z)), 360.0)
		var dd := clampf(wrapf(bearing - yaw, -180.0, 180.0), -60.0, 60.0)
		var x := size.x * 0.5 + dd * px_per_deg
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, y + 36), Vector2(x - 8, y + 46), Vector2(x + 8, y + 46)]), ACCENT)
	c.draw_line(Vector2(size.x * 0.5, y - 4), Vector2(size.x * 0.5, y + 8), INK, 3.0)


func _draw_vitals(c: Control, size: Vector2) -> void:
	var p := m.player
	var x := 40.0
	var y := size.y - 70.0
	var bw := 360.0
	c.draw_rect(Rect2(x, y, bw, 16), Color(0, 0, 0, 0.45))
	c.draw_rect(Rect2(x, y, bw * p.hp / 100.0, 16), RED if p.hp < 35.0 else INK)
	# helmet and armour durability, coloured by level
	var gy := y - 14.0
	for g in [p.armor, p.helmet]:
		if g == null:
			continue
		var gd: Dictionary = Items.DEF[g.k]
		c.draw_rect(Rect2(x, gy, bw, 7), Color(0, 0, 0, 0.45))
		c.draw_rect(Rect2(x, gy, bw * float(g.dur) / float(gd.dur), 7), Items.RARITY_COLORS[gd.r].lightened(0.2))
		c.draw_string(num_font, Vector2(x + bw + 10, gy + 9), ("頭" if gd.t == "helmet" else "甲") + str(gd.lv), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, DIM)
		gy -= 13.0
	c.draw_string(num_font, Vector2(x, y + 50), "%d" % ceili(p.hp), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, INK)
	c.draw_string(get_theme_default_font(), Vector2(x + 90, y + 46), "醫療 ×%d    手雷 ×%d" % [p.heals, p.grenades], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, DIM)
	if p.healing > 0.0:
		c.draw_rect(Rect2(x, y + 20, bw * (1.0 - p.healing / p.heal_total), 5), Color(0.4, 0.9, 0.5))


func _draw_waypoints(c: Control, size: Vector2) -> void:
	var cam := m.player.camera
	for o in m.objective_points():
		var pt: Vector3 = o[0]
		var wp: Vector3 = pt + Vector3(0, 1.2, 0)
		if cam.is_position_behind(wp):
			continue
		var sp := cam.unproject_position(wp)
		var vp := get_viewport().get_visible_rect().size
		sp = sp * size / vp
		sp = sp.clamp(Vector2(40, 90), size - Vector2(40, 90))
		var d := m.player.global_position.distance_to(pt)
		c.draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -12), sp + Vector2(10, 0), sp + Vector2(0, 12), sp + Vector2(-10, 0)]), ACCENT)
		c.draw_string(get_theme_default_font(), sp + Vector2(-80, 40), "%s %dm" % [o[1], int(d)], HORIZONTAL_ALIGNMENT_CENTER, 160, 22, INK)
