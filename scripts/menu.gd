extends Control
class_name Menu
## Main menu, settings and the after-action report.

signal start_requested

var _main: Control
var _settings: Control
var _result_box: Control
var _diff_btn: Button
var _best: Label

const DIFF := ["新兵", "老兵", "精英"]
const QUALITY := ["流暢", "均衡", "高畫質", "極致（需重啟）"]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.07)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var art_path := "res://assets/ui/menu_background.jpg"
	if ResourceLoader.exists(art_path):
		var tr := TextureRect.new()
		tr.texture = load(art_path)
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.modulate = Color(0.7, 0.7, 0.7)
		add_child(tr)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 90)
	add_child(margin)
	var cols := HBoxContainer.new()
	margin.add_child(cols)
	_main = VBoxContainer.new()
	_main.add_theme_constant_override("separation", 20)
	_main.alignment = BoxContainer.ALIGNMENT_CENTER
	_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(_main)
	var title := UiKit.label("GUNARENA", 120, UiKit.INK)
	title.add_theme_font_override("font", load("res://assets/fonts/Rajdhani-Bold.ttf"))
	_main.add_child(title)
	_main.add_child(UiKit.label("港區突襲　搜刮・撤離", 40, UiKit.ACCENT))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 30
	_main.add_child(spacer)
	var start := UiKit.button("開始行動")
	start.pressed.connect(func(): start_requested.emit())
	_main.add_child(start)
	_diff_btn = UiKit.button("")
	_diff_btn.pressed.connect(func():
		Game.set_setting("difficulty", (Game.settings.difficulty + 1) % 3)
		_refresh())
	_main.add_child(_diff_btn)
	var set_btn := UiKit.button("設定")
	set_btn.pressed.connect(func(): _show_settings(true))
	_main.add_child(set_btn)
	var cred_btn := UiKit.button("素材來源")
	cred_btn.pressed.connect(func(): _credits.visible = true)
	_main.add_child(cred_btn)
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		var quit := UiKit.button("離開")
		quit.pressed.connect(func(): get_tree().quit())
		_main.add_child(quit)
	_best = UiKit.label("", 26, Color(1, 1, 1, 0.6))
	_main.add_child(_best)
	_result_box = VBoxContainer.new()
	_result_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_result_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(_result_box)
	_build_settings()
	_build_credits()
	_refresh()
	_show_result()
	start.grab_focus()


func _refresh() -> void:
	_diff_btn.text = "難度：" + DIFF[Game.settings.difficulty]
	_best.text = "倉庫資產 ¥%s　　最高分 %d" % [Hud.money(Game.stash_value), Game.best_score]


func _show_result() -> void:
	var r := Game.last_result
	if r.is_empty():
		return
	var p := UiKit.panel()
	_result_box.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiKit.label("撤離成功" if r.win else "行動失敗", 56, UiKit.ACCENT if r.win else Color(0.92, 0.3, 0.25)))
	var rows := [
		["得分", str(r.score)], ["擊殺", str(r.kills)], ["爆頭", str(r.headshots)],
		["帶出價值", "¥" + Hud.money(r.get("extracted_value", 0))], ["命中率", "%d%%" % int(r.accuracy * 100.0)],
		["用時", "%d:%02d" % [int(r.time) / 60, int(r.time) % 60]],
	]
	for row in rows:
		var h := HBoxContainer.new()
		var a := UiKit.label(row[0], 30, Color(1, 1, 1, 0.65))
		a.custom_minimum_size.x = 220
		h.add_child(a)
		h.add_child(UiKit.label(row[1], 30))
		v.add_child(h)


func _build_settings() -> void:
	_settings = ColorRect.new()
	(_settings as ColorRect).color = Color(0, 0, 0, 0.7)
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.visible = false
	add_child(_settings)
	var p := UiKit.panel()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(980, 0)
	_settings.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UiKit.label("設定", 48, UiKit.ACCENT))
	_slider(v, "觸控靈敏度", "touch_sensitivity", 0.05, 0.6, 0.01)
	_slider(v, "滑鼠靈敏度", "look_sensitivity", 0.02, 0.4, 0.005)
	_slider(v, "開鏡靈敏度倍率", "aim_sensitivity_mult", 0.2, 1.2, 0.05)
	_slider(v, "視野 FOV", "fov", 60.0, 100.0, 1.0)
	_slider(v, "解析度比例", "render_scale", 0.5, 1.0, 0.05)
	_slider(v, "音量", "master_volume", 0.0, 1.0, 0.05)
	_choice(v, "畫質", "quality", QUALITY)
	_toggle(v, "輔助瞄準", "aim_assist")
	_toggle(v, "自動開火（準星對準敵人時）", "auto_fire")
	_toggle(v, "左側開火鍵", "left_fire_button")
	_toggle(v, "反轉上下視角", "invert_y")
	var back := UiKit.button("返回")
	back.pressed.connect(func(): _show_settings(false))
	v.add_child(back)


var _credits: Control


## Attribution for the CC BY models (full list in assets/CREDITS.md).
func _build_credits() -> void:
	_credits = ColorRect.new()
	(_credits as ColorRect).color = Color(0, 0, 0, 0.85)
	_credits.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits.visible = false
	add_child(_credits)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 60)
	_credits.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	v.add_child(UiKit.label("素材來源", 44, UiKit.ACCENT))
	var t := RichTextLabel.new()
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.scroll_active = true
	t.add_theme_font_size_override("normal_font_size", 20)
	var f := FileAccess.open("res://assets/CREDITS.md", FileAccess.READ)
	t.text = f.get_as_text() if f else "Poly Haven, Quaternius, Sketchfab (CC BY 4.0), OpenGameArt, Freesound"
	v.add_child(t)
	var back := UiKit.button("返回")
	back.pressed.connect(func(): _credits.visible = false)
	v.add_child(back)


func _row(parent: Control, text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 64
	var l := UiKit.label(text, 28)
	l.custom_minimum_size.x = 420
	h.add_child(l)
	parent.add_child(h)
	return h


func _slider(parent: Control, text: String, key: String, lo: float, hi: float, step: float) -> void:
	var h := _row(parent, text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = Game.settings[key]
	s.custom_minimum_size = Vector2(380, 56)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var val := UiKit.label(str(s.value), 26, UiKit.ACCENT)
	val.custom_minimum_size.x = 90
	s.value_changed.connect(func(x):
		val.text = str(snappedf(x, step))
		Game.set_setting(key, x))
	h.add_child(s)
	h.add_child(val)


func _choice(parent: Control, text: String, key: String, options: Array) -> void:
	var h := _row(parent, text)
	var b := UiKit.button(options[Game.settings[key]], 380)
	b.custom_minimum_size.y = 60
	b.pressed.connect(func():
		Game.set_setting(key, (Game.settings[key] + 1) % options.size())
		b.text = options[Game.settings[key]])
	h.add_child(b)


func _toggle(parent: Control, text: String, key: String) -> void:
	var h := _row(parent, text)
	var c := CheckButton.new()
	c.button_pressed = Game.settings[key]
	c.custom_minimum_size = Vector2(120, 56)
	c.toggled.connect(func(on): Game.set_setting(key, on))
	h.add_child(c)


func _show_settings(on: bool) -> void:
	_settings.visible = on
