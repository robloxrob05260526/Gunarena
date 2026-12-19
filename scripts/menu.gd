extends Control
class_name Menu
## Lobby, laid out like the Gray-arena lobby: top bar with tabs and wallet,
## the operator on a hexagon pad in the middle, loadout panel on the left,
## map card and deploy button on the right; stash and market pages.

signal start_requested

const DIFF := ["新兵", "老兵", "精英"]
const DIFF_DESC := ["敵人多半沒穿甲、只用低級子彈", "敵人穿 1–3 級甲、反應中等", "敵人穿高級甲、槍法準，菁英常帶 5 級以上裝備"]
const QUALITY := ["流暢", "均衡", "高畫質", "極致（需重啟）"]
const CELL := 74.0

var stage: LobbyStage
var _settings: Control
var _credits: Control
var _pages := {}
var _tabs := {}
var _page := "deploy"
var _money_lbl: Label
var _stash_lbl: Label
var _toast: Label
var _toast_t := 0.0
var _popup: Control
var _popup_box: VBoxContainer

# deploy page
var _slot_box: VBoxContainer
var _pack_view: GridView
var _safe_view: GridView
var _pack_title: Label
var _safe_title: Label
var _eq_val: Label
var _diff_title: Label
var _diff_desc: Label
var _go_sub: Label
var _free_btn: Button
# stash page
var _stash_view: GridView
var _stash_detail: VBoxContainer
var _stash_kv: VBoxContainer
var _stash_filter := "all"
var _stash_chips := {}
# market page
var _market_grid: GridContainer
var _market_cat := "gun"
var _market_chips := {}
var _market_stats: VBoxContainer

var _sel = null
var _sel_from := ""   # stash | pack | safe | eq
var _sel_slot := ""
var _drag_from := -1.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# the parent is a plain Node, so anchors have nothing to follow: track the viewport
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	stage = LobbyStage.new()
	add_child(stage)
	var shade := TextureRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.16, 0.72, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.6)])
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(shade)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 0)
	add_child(v)
	_build_top_bar(v)
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	v.add_child(margin)
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(body)
	_pages.deploy = _build_deploy()
	_pages.stash = _build_stash()
	_pages.market = _build_market()
	for k in _pages:
		_pages[k].set_anchors_preset(Control.PRESET_FULL_RECT)
		body.add_child(_pages[k])
	_build_popup()
	_toast = UiKit.label("", 30, UiKit.ACCENT)
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y -= 150
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_toast.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_toast)
	_build_settings()
	_build_credits()
	Profile.changed.connect(_refresh)
	_show_page("deploy")
	_show_result()


func _process(delta: float) -> void:
	_toast_t -= delta
	_toast.modulate.a = clampf(_toast_t, 0.0, 1.0)


func toast(t: String) -> void:
	_toast.text = t
	_toast_t = 2.5


# ---------------------------------------------------------------- top bar
func _build_top_bar(parent: Control) -> void:
	var bar := PanelContainer.new()
	var bs := UiKit.box(UiKit.BG, UiKit.EDGE, 0)
	bs.border_width_bottom = 1
	bs.content_margin_left = 28
	bs.content_margin_right = 28
	bar.add_theme_stylebox_override("panel", bs)
	parent.add_child(bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	bar.add_child(h)
	var logo := HBoxContainer.new()
	logo.add_theme_constant_override("separation", 10)
	logo.custom_minimum_size.x = 330
	h.add_child(logo)
	logo.add_child(UiKit.label("▲", 34, UiKit.ACCENT))
	var title := UiKit.label("GUNARENA", 40, UiKit.INK)
	title.add_theme_font_override("font", UiKit.num_font())
	logo.add_child(title)
	for t in [["deploy", "出擊"], ["stash", "倉庫"], ["market", "交易行"]]:
		var b := UiKit.tab(t[1])
		var id: String = t[0]
		b.pressed.connect(func(): _show_page(id))
		_tabs[id] = b
		h.add_child(b)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	for t in [["設定", func(): _settings.visible = true], ["素材來源", func(): _credits.visible = true]]:
		var b := UiKit.button(t[0], 0)
		b.custom_minimum_size = Vector2(0, 58)
		b.add_theme_font_size_override("font_size", 24)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(t[1])
		h.add_child(b)
	h.add_child(_wallet("倉庫價值", false))
	h.add_child(_wallet("資金", true))
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		var quit := UiKit.button("離開", 0)
		quit.custom_minimum_size = Vector2(0, 58)
		quit.add_theme_font_size_override("font_size", 24)
		quit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		quit.pressed.connect(func(): get_tree().quit())
		h.add_child(quit)


func _wallet(cap: String, money: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.box(Color("141618"), UiKit.EDGE, 1, 2, 18.0))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var c := UiKit.label(cap, 22, UiKit.MUT)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c)
	if money:
		var coin := UiKit.label("◎", 26, UiKit.ACCENT)
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(coin)
	var l := UiKit.label("", 38, UiKit.INK)
	l.add_theme_font_override("font", UiKit.num_font())
	h.add_child(l)
	if money:
		_money_lbl = l
	else:
		_stash_lbl = l
	return p


func _show_page(id: String) -> void:
	_page = id
	_sel = null
	for k in _pages:
		_pages[k].visible = k == id
		_tabs[k].button_pressed = k == id
	stage.visible = true
	_refresh()


func _header(parent: Control, text: String, right: Control = null) -> void:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := UiKit.label(text, 30, Color("d9d7cf"))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	if right:
		h.add_child(right)
	var line := ColorRect.new()
	line.color = UiKit.LINE
	line.custom_minimum_size.y = 1
	parent.add_child(line)


func _small_btn(text: String, cb: Callable, w := 0.0) -> Button:
	var b := UiKit.button(text, w)
	b.custom_minimum_size.y = 58
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(cb)
	return b


func _chip(text: String, cb: Callable) -> Button:
	var b := UiKit.tab(text)
	b.custom_minimum_size.y = 60
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(cb)
	return b


# ---------------------------------------------------------------- deploy page
func _build_deploy() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# left: loadout
	var lp := UiKit.panel(20)
	lp.custom_minimum_size.x = 720
	h.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 12)
	lp.add_child(lv)
	var op := PanelContainer.new()
	op.add_theme_stylebox_override("panel", UiKit.box(Color("141a1d"), UiKit.EDGE, 1, 2, 16.0))
	var ol := UiKit.label("●  幹員 白鷺", 24, UiKit.INK)
	op.add_child(ol)
	_header(lv, "配裝", op)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 10)
	sc.add_child(inner)
	_slot_box = VBoxContainer.new()
	_slot_box.add_theme_constant_override("separation", 10)
	inner.add_child(_slot_box)
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 12)
	inner.add_child(pr)
	_pack_title = UiKit.label("", 24, UiKit.MUT)
	_pack_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pack_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pr.add_child(_pack_title)
	pr.add_child(_small_btn("一鍵補彈", func(): toast(Profile.auto_ammo())))
	_pack_view = GridView.new({}, CELL)
	_pack_view.item_pressed.connect(func(it): _select(it, "pack"))
	inner.add_child(_pack_view)
	_safe_title = UiKit.label("", 24, UiKit.MUT)
	inner.add_child(_safe_title)
	_safe_view = GridView.new({}, CELL)
	_safe_view.item_pressed.connect(func(it): _select(it, "safe"))
	inner.add_child(_safe_view)
	# middle: the operator, drag to turn
	var mid := Control.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_STOP
	mid.gui_input.connect(_stage_input)
	h.add_child(mid)
	var hint := UiKit.label("左右拖曳旋轉角色", 22, Color("cfd3c4"))
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y -= 46
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_stylebox_override("normal", UiKit.box(Color(0, 0, 0, 0.5), Color(1, 1, 1, 0.1), 1, 2, 14.0))
	mid.add_child(hint)
	# right: map card + deploy
	var rv := VBoxContainer.new()
	rv.custom_minimum_size.x = 600
	rv.add_theme_constant_override("separation", 18)
	h.add_child(rv)
	var card := UiKit.panel(0)
	rv.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	card.add_child(cv)
	var shot := TextureRect.new()
	shot.texture = load("res://assets/ui/map_harbor.jpg")
	shot.custom_minimum_size = Vector2(600, 250)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shot.clip_contents = true
	cv.add_child(shot)
	var fade := TextureRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fg := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gr.colors = PackedColorArray([Color(0.05, 0.07, 0.08, 0), Color(0.05, 0.07, 0.08, 0), Color(0.05, 0.07, 0.08, 0.96)])
	fg.gradient = gr
	fg.fill_to = Vector2(0, 1)
	fade.texture = fg
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	shot.add_child(fade)
	var tbox := VBoxContainer.new()
	tbox.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	tbox.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tbox.position = Vector2(22, -14)
	tbox.add_theme_constant_override("separation", -6)
	shot.add_child(tbox)
	tbox.add_child(UiKit.label("撤離行動　·　戰區", 22, UiKit.ACCENT))
	tbox.add_child(UiKit.label("港區突襲", 50, UiKit.INK))
	var pad := MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 20)
	cv.add_child(pad)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 14)
	pad.add_child(pv)
	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 8)
	tags.add_theme_constant_override("v_separation", 8)
	pv.add_child(tags)
	for t in ["港區中型地圖", "20 分鐘", "3 個撤離點", "30+ 名敵人"]:
		var tl := UiKit.label(t, 22, Color("c9cec8"))
		tl.add_theme_stylebox_override("normal", UiKit.box(Color("11191c"), Color(1, 1, 1, 0.12), 1, 1, 12.0))
		tags.add_child(tl)
	var diff := Button.new()
	diff.custom_minimum_size.y = 150
	diff.add_theme_stylebox_override("normal", UiKit.box(Color(0.21, 0.86, 0.58, 0.08), Color(0.21, 0.86, 0.58, 0.75), 2, 2))
	diff.add_theme_stylebox_override("hover", UiKit.box(Color(0.21, 0.86, 0.58, 0.13), UiKit.ACCENT, 2, 2))
	diff.add_theme_stylebox_override("pressed", UiKit.box(Color(0.21, 0.86, 0.58, 0.18), UiKit.ACCENT, 2, 2))
	diff.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	diff.pressed.connect(func():
		Sfx.play("ui_click", -6.0)
		Game.set_setting("difficulty", (Game.settings.difficulty + 1) % 3)
		_refresh())
	pv.add_child(diff)
	var dv := VBoxContainer.new()
	dv.set_anchors_preset(Control.PRESET_FULL_RECT)
	dv.offset_left = 20
	dv.offset_top = 12
	dv.offset_right = -20
	dv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diff.add_child(dv)
	_diff_title = UiKit.label("", 32, UiKit.INK)
	dv.add_child(_diff_title)
	dv.add_child(UiKit.label("點此切換難度：新兵／老兵／精英", 22, UiKit.MUT))
	var dl := ColorRect.new()
	dl.color = Color(1, 1, 1, 0.12)
	dl.custom_minimum_size.y = 2
	dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dv.add_child(dl)
	_diff_desc = UiKit.label("", 22, UiKit.MUT)
	_diff_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_diff_desc)
	var ev := HBoxContainer.new()
	pv.add_child(ev)
	var el := UiKit.label("攜帶裝備價值", 26, UiKit.MUT)
	el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	el.size_flags_vertical = Control.SIZE_SHRINK_END
	ev.add_child(el)
	_eq_val = UiKit.label("", 44, UiKit.INK)
	_eq_val.add_theme_font_override("font", UiKit.num_font())
	ev.add_child(_eq_val)
	_free_btn = UiKit.button("領取免費應急裝備", 0)
	_free_btn.pressed.connect(func():
		Profile.give_free_kit()
		toast("已領取 AKM 與 90 發子彈"))
	rv.add_child(_free_btn)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv.add_child(spacer)
	var go := UiKit.primary("", 0)
	go.custom_minimum_size.y = 128
	go.pressed.connect(_deploy)
	rv.add_child(go)
	var gv := VBoxContainer.new()
	gv.set_anchors_preset(Control.PRESET_FULL_RECT)
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	gv.add_theme_constant_override("separation", -4)
	gv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	go.add_child(gv)
	var gt := UiKit.label("開 始 行 動", 50, Color("0a2418"))
	gt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gv.add_child(gt)
	_go_sub = UiKit.label("", 22, Color(0.04, 0.14, 0.09, 0.8))
	_go_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gv.add_child(_go_sub)
	return h


func _stage_input(e: InputEvent) -> void:
	if e is InputEventScreenDrag:
		stage.turn(e.relative.x)
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		stage.turn(e.relative.x)


func _deploy() -> void:
	if Profile.guns().is_empty():
		toast("至少要帶一把槍（倉庫裡點槍→裝備）")
		return
	var no_ammo := []
	for g in Profile.guns():
		if Items.ammo_count(Profile.pack, Items.DEF[g.k].cal) == 0 and int(g.get("lm", 0)) == 0:
			no_ammo.append(Items.item_name(g))
	if no_ammo.size() > 0:
		toast("%s 沒有子彈，先按「一鍵補彈」" % "、".join(no_ammo))
		return
	start_requested.emit()


## One loadout card: slot name, item name, a stats line, the item picture on
## the right and a coloured bottom edge; the main weapon card is highlighted.
func _slot_card(slot: String, wide: bool) -> Button:
	var it = Profile.eq[slot]
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 158 if wide else 136)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col: Color = Items.color(it) if it != null else Color(1, 1, 1, 0.1)
	var bg := Color("15191c")
	if slot == "main" and it != null:
		bg = Color(0.12, 0.2, 0.17)
	var n := UiKit.box(bg, UiKit.EDGE, 1, 2)
	n.border_width_bottom = 4
	n.border_color = UiKit.ACCENT if slot == "main" and it != null else (col if it != null else UiKit.EDGE)
	if it == null:
		n.bg_color = Color(0, 0, 0, 0.25)
	var hv := n.duplicate() as StyleBoxFlat
	hv.bg_color = bg.lightened(0.05)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var icon := TextureRect.new()
	icon.texture = Items.icon(it.k) if it != null else null
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.anchor_left = 0.42 if wide else 0.5
	icon.anchor_right = 1.0
	icon.anchor_bottom = 1.0
	icon.offset_top = 10
	icon.offset_bottom = -10
	icon.offset_right = -10
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 18
	v.offset_top = 10
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(UiKit.label(Profile.SLOT_NAMES[slot], 22, UiKit.MUT))
	var nm := UiKit.label(Items.item_name(it) if it != null else "（空）", 30, UiKit.INK if it != null else UiKit.MUT)
	nm.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	nm.add_theme_constant_override("shadow_offset_y", 2)
	v.add_child(nm)
	if it != null:
		var d: Dictionary = Items.DEF[it.k]
		var sub := ""
		if d.t == "gun":
			var wd := WeaponManager.def_for(it)
			sub = "傷害 %d・彈匣 %d・%s" % [int(wd.damage), int(wd.mag), Items.CAL[d.cal][0]]
		elif d.t == "bag":
			sub = "%d×%d 格" % [int(d.cw), int(d.ch)]
		elif it.has("dur"):
			sub = "耐久 %d／%d" % [ceili(float(it.dur)), int(d.dur)]
		var sl := UiKit.label(sub, 22, UiKit.MUT)
		v.add_child(sl)
		if it.has("dur"):
			var bar_bg := ColorRect.new()
			bar_bg.color = Color(0, 0, 0, 0.55)
			bar_bg.custom_minimum_size = Vector2(170, 5)
			bar_bg.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(bar_bg)
			var bar := ColorRect.new()
			bar.color = Color("93ab79")
			bar.size = Vector2(170 * clampf(float(it.dur) / float(d.dur), 0.0, 1.0), 5)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bar_bg.add_child(bar)
		var s: String = slot
		b.pressed.connect(func():
			_sel_slot = s
			_select(it, "eq"))
	else:
		b.pressed.connect(func(): toast("到倉庫點選物品後按「裝備」"))
	return b


func _fill_slots() -> void:
	for c in _slot_box.get_children():
		c.queue_free()
	_slot_box.add_child(_slot_card("main", true))
	for pair in [["main2", "helmet"], ["armor", "bag"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		_slot_box.add_child(h)
		for s in pair:
			h.add_child(_slot_card(s, false))


# ---------------------------------------------------------------- stash page
const STASH_FILTERS := [["all", "全部"], ["gun", "槍械"], ["gear", "防具背包"], ["med", "消耗品"], ["ammo", "彈藥"], ["loot", "收藏品"]]


func _build_stash() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	var lp := UiKit.panel(0)
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 0)
	lp.add_child(lv)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 0)
	lv.add_child(chips)
	for f in STASH_FILTERS:
		var id: String = f[0]
		var b := _chip(f[1], func():
			_stash_filter = id
			_refresh())
		_stash_chips[id] = b
		chips.add_child(b)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips.add_child(sp)
	chips.add_child(_small_btn("整理", func():
		Profile.overflow(Items.regrid(Profile.stash, Profile.STASH_W, Profile.STASH_H))
		Profile.save()))
	chips.add_child(_small_btn("賣出全部收藏品", _sell_all_loot))
	var line := ColorRect.new()
	line.color = UiKit.LINE
	line.custom_minimum_size.y = 1
	lv.add_child(line)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 16)
	sc.add_child(m)
	_stash_view = GridView.new({}, 84.0)
	_stash_view.item_pressed.connect(func(it): _select(it, "stash"))
	m.add_child(_stash_view)
	var rp := UiKit.panel(20)
	rp.custom_minimum_size.x = 560
	h.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	rp.add_child(rv)
	_header(rv, "倉庫")
	_stash_kv = VBoxContainer.new()
	rv.add_child(_stash_kv)
	_stash_detail = VBoxContainer.new()
	_stash_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stash_detail.add_theme_constant_override("separation", 10)
	rv.add_child(_stash_detail)
	return h


func _kv(parent: Control, k: String, v: String) -> void:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 52
	parent.add_child(h)
	var a := UiKit.label(k, 24, UiKit.MUT)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var b := UiKit.label(v, 28, UiKit.INK)
	b.add_theme_font_override("font", UiKit.num_font())
	h.add_child(b)
	var line := ColorRect.new()
	line.color = UiKit.LINE
	line.custom_minimum_size.y = 1
	parent.add_child(line)


func _match_filter(it: Dictionary) -> bool:
	var t: String = Items.DEF[it.k].t
	match _stash_filter:
		"all":
			return true
		"gear":
			return t in ["helmet", "armor", "bag"]
		"med":
			return t in ["med", "gren"]
	return t == _stash_filter


func _sell_all_loot() -> void:
	var total := 0
	for it in Profile.stash.items.duplicate():
		if Items.DEF[it.k].t == "loot":
			total += Items.sell_value(it)
			Items.grid_remove(Profile.stash, it)
	if total == 0:
		toast("倉庫裡沒有收藏品")
		return
	Profile.money += total
	Profile.save()
	Sfx.play("pickup", -4.0)
	toast("賣出收藏品，獲得 ¥%s" % Hud.money(total))


# ---------------------------------------------------------------- market page
const MARKET := {
	"gun": ["ar", "k47", "s98"],
	"ammo": [],
	"helmet": ["h1", "h2", "h3", "h4", "h5"],
	"armor": ["a1", "a2", "a3", "a4", "a5"],
	"bag": ["b1", "b2", "b3"],
	"med": ["band", "ifak", "med", "surg", "pain", "morph", "energy", "stim", "arep", "gren"],
	"safe": [],
}
const MARKET_NAMES := {"gun": "槍械", "ammo": "彈藥", "helmet": "頭盔", "armor": "護甲", "bag": "背包", "med": "消耗品", "safe": "安全箱"}


func _build_market() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	var lp := UiKit.panel(0)
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 0)
	lp.add_child(lv)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 0)
	lv.add_child(chips)
	for k in MARKET:
		var id: String = k
		var b := _chip(MARKET_NAMES[k], func():
			_market_cat = id
			_refresh())
		_market_chips[k] = b
		chips.add_child(b)
	var line := ColorRect.new()
	line.color = UiKit.LINE
	line.custom_minimum_size.y = 1
	lv.add_child(line)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	sc.add_child(m)
	_market_grid = GridContainer.new()
	_market_grid.columns = 3
	_market_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_grid.add_theme_constant_override("h_separation", 12)
	_market_grid.add_theme_constant_override("v_separation", 12)
	m.add_child(_market_grid)
	var rp := UiKit.panel(20)
	rp.custom_minimum_size.x = 480
	h.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	rp.add_child(rv)
	_header(rv, "戰績與設定")
	_market_stats = VBoxContainer.new()
	rv.add_child(_market_stats)
	var note := UiKit.label("交易行買的東西放進倉庫，到「出擊」頁裝備。陣亡會失去身上裝備，安全箱物品永久保留。收藏品全額賣出，其他物品七成回收。", 22, UiKit.MUT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(note)
	rv.add_child(_small_btn("靈敏度・開鏡・畫質設定", func(): _settings.visible = true))
	rv.add_child(_small_btn("素材來源", func(): _credits.visible = true))
	return h


func _fill_market() -> void:
	for c in _market_grid.get_children():
		c.queue_free()
	for k in _market_chips:
		_market_chips[k].button_pressed = k == _market_cat
	var avail := size.x - 48 - 480 - 20 - 28
	_market_grid.columns = maxi(2, int(avail / 560.0))
	for c in _market_stats.get_children():
		c.queue_free()
	_kv(_market_stats, "出擊次數", str(Profile.raids))
	_kv(_market_stats, "成功撤離", str(Profile.extracts))
	_kv(_market_stats, "累計擊殺", str(Profile.kills))
	if _market_cat == "safe":
		var lv := Profile.safe_level
		var cur: Array = Profile.SAFE_SIZES[lv]
		if lv + 1 < Profile.SAFE_SIZES.size():
			var nx: Array = Profile.SAFE_SIZES[lv + 1]
			var up := func():
				var e := Profile.upgrade_safe()
				toast(e if e != "" else "安全箱已擴充")
			_market_card("", "安全箱擴充 %d×%d → %d×%d" % [cur[0], cur[1], nx[0], nx[1]], "陣亡時安全箱內的物品不會遺失。", nx[2], up, Color("1fc8bb"))
		else:
			_market_grid.add_child(UiKit.label("安全箱已是最大（%d×%d）" % [cur[0], cur[1]], 28))
		return
	var keys: Array = MARKET[_market_cat]
	if _market_cat == "ammo":
		var cals := []
		for g in Profile.guns():
			if not cals.has(Items.DEF[g.k].cal):
				cals.append(Items.DEF[g.k].cal)
		for c in Items.CAL:
			if not cals.has(c):
				cals.append(c)
		keys = []
		for c in cals:
			for lv in range(1, 6):
				keys.append(Items.ammo_key(c, lv))
	for k in keys:
		var d: Dictionary = Items.DEF[k]
		var price: int = d.price * (int(d.st) if d.t == "ammo" else 1)
		var nm: String = d.n + ("　×%d" % int(d.st) if d.t == "ammo" else "")
		var key: String = k
		var desc: String = d.get("d", "")
		if d.t == "gun":
			var wd := WeaponManager.def_for({"k": k})
			desc = "%s・傷害 %d・射速 %d・彈匣 %d" % [Items.CAL[d.cal][0], int(wd.damage), int(wd.rpm), int(wd.mag)]
		var cb := func():
			var e := Profile.buy(key)
			if e == "":
				Sfx.play("pickup", -6.0)
			toast(e if e != "" else "已購買 %s，放入倉庫" % d.n)
		_market_card(k, nm, desc, price, cb, Items.RARITY_COLORS[d.r])


func _market_card(k: String, nm: String, desc: String, price: int, cb: Callable, col: Color) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(520, 176)
	card.add_theme_stylebox_override("panel", UiKit.box(Color("141517"), UiKit.EDGE, 1, 2))
	_market_grid.add_child(card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	card.add_child(h)
	var ic := PanelContainer.new()
	ic.custom_minimum_size = Vector2(190, 0)
	var ist := UiKit.box(Color(col.r * 0.1 + 0.06, col.g * 0.1 + 0.065, col.b * 0.1 + 0.07), Color(0, 0, 0, 0), 0)
	ist.border_width_bottom = 3
	ist.border_color = col
	ic.add_theme_stylebox_override("panel", ist)
	h.add_child(ic)
	var tr := TextureRect.new()
	tr.texture = Items.icon(k) if k != "" else null
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(170, 120)
	ic.add_child(tr)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	var top := MarginContainer.new()
	top.add_theme_constant_override("margin_top", 10)
	top.add_theme_constant_override("margin_right", 12)
	v.add_child(top)
	var name_l := UiKit.label(nm, 26, col.lightened(0.35))
	name_l.add_theme_stylebox_override("normal", UiKit.box(Color(col.r, col.g, col.b, 0.16), Color(0, 0, 0, 0), 0, 1, 10.0))
	name_l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top.add_child(name_l)
	var dl := UiKit.label(desc, 20, UiKit.MUT)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(dl)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var coin := UiKit.label("◎", 24, UiKit.MUT)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coin)
	var pl := UiKit.label(Hud.money(price), 34, UiKit.INK if Profile.money >= price else Color("ff4d4d"))
	pl.add_theme_font_override("font", UiKit.num_font())
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(pl)
	var b := UiKit.outline("購買", 130)
	b.custom_minimum_size.y = 56
	b.add_theme_font_size_override("font_size", 24)
	b.disabled = Profile.money < price
	b.pressed.connect(cb)
	var bm := MarginContainer.new()
	bm.add_theme_constant_override("margin_right", 12)
	bm.add_theme_constant_override("margin_bottom", 10)
	bm.add_child(b)
	row.add_child(bm)


# ---------------------------------------------------------------- selection and actions
func _build_popup() -> void:
	_popup = ColorRect.new()
	(_popup as ColorRect).color = Color(0, 0, 0, 0.55)
	_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup.visible = false
	_popup.gui_input.connect(func(e):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			_sel = null
			_refresh())
	add_child(_popup)
	var p := UiKit.panel(26)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(620, 0)
	_popup.add_child(p)
	_popup_box = VBoxContainer.new()
	_popup_box.add_theme_constant_override("separation", 10)
	p.add_child(_popup_box)


func _select(it: Dictionary, from: String) -> void:
	_sel = it
	_sel_from = from
	Sfx.play("ui_click", -8.0)
	_refresh()


func _grid_of(from: String) -> Dictionary:
	match from:
		"stash":
			return Profile.stash
		"pack":
			return Profile.pack
		"safe":
			return Profile.safe
	return {}


func _detail(box: VBoxContainer) -> void:
	for c in box.get_children():
		c.queue_free()
	if _sel == null:
		var hint := UiKit.label("點物品可以看詳情、裝備、放入背包或安全箱、出售。", 22, UiKit.MUT)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(hint)
		return
	var it: Dictionary = _sel
	var d: Dictionary = Items.DEF[it.k]
	var col := Items.color(it)
	var ic := PanelContainer.new()
	ic.add_theme_stylebox_override("panel", UiKit.box(Color(col.r * 0.12 + 0.06, col.g * 0.12 + 0.065, col.b * 0.12 + 0.07), UiKit.EDGE, 1, 2))
	box.add_child(ic)
	var tr := TextureRect.new()
	tr.texture = Items.icon(it.k)
	tr.custom_minimum_size = Vector2(380, 180)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.add_child(tr)
	box.add_child(UiKit.label(d.n, 32, UiKit.INK))
	var tag := UiKit.label(Items.RARITY_NAMES[clampi(d.r, 0, 6)], 20, Color("111111"))
	tag.add_theme_stylebox_override("normal", UiKit.box(col, col, 0, 3, 10.0))
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(tag)
	_kv(box, "價值", "¥" + Hud.money(Items.value(it)))
	_kv(box, "出售", "¥" + Hud.money(Items.sell_value(it)))
	if d.t == "ammo":
		_kv(box, "數量", "%d／%d" % [int(it.n), int(d.st)])
	elif it.has("dur"):
		_kv(box, "耐久", "%d／%d" % [ceili(float(it.dur)), int(d.dur)])
	elif d.t == "gun":
		var wd := WeaponManager.def_for(it)
		_kv(box, "口徑", Items.CAL[d.cal][0])
		_kv(box, "傷害／射速／彈匣", "%d／%d／%d" % [int(wd.damage), int(wd.rpm), int(wd.mag)])
	var desc := UiKit.label(d.get("d", ""), 22, UiKit.MUT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 380
	box.add_child(desc)
	var acts := []
	var g := _grid_of(_sel_from)
	match _sel_from:
		"stash":
			if d.has("slot"):
				acts.append(["裝備", func(): _act(Profile.equip(it, g), "倉庫空間不足"), true])
			acts.append(["放入背包", func(): _act(Profile.move(it, g, Profile.pack), "背包空間不足"), false])
			acts.append(["放入安全箱", func(): _act(Profile.move(it, g, Profile.safe), "安全箱空間不足"), false])
			acts.append(["出售 ¥" + Hud.money(Items.sell_value(it)), func(): _sell(it, g), false])
		"pack", "safe":
			acts.append(["放回倉庫", func(): _act(Profile.move(it, g, Profile.stash), "倉庫空間不足"), false])
			if d.has("slot"):
				acts.append(["裝備", func(): _act(Profile.equip(it, g), "倉庫空間不足"), true])
			acts.append(["出售 ¥" + Hud.money(Items.sell_value(it)), func(): _sell(it, g), false])
		"eq":
			acts.append(["卸下放回倉庫", func(): _act(Profile.unequip(_sel_slot), "倉庫空間不足"), false])
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	for a in acts:
		var b: Button = UiKit.primary(a[0], 0) if a[2] else UiKit.button(a[0], 0)
		b.custom_minimum_size.y = 70
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(a[1])
		box.add_child(b)


func _act(ok: bool, fail: String) -> void:
	if not ok:
		toast(fail)
		return
	_sel = null
	Sfx.play("ui_click", -6.0)
	_refresh()


func _sell(it: Dictionary, g: Dictionary) -> void:
	var v := Profile.sell(it, g)
	Sfx.play("pickup", -4.0)
	toast("出售 %s，獲得 ¥%s" % [Items.item_name(it), Hud.money(v)])
	_sel = null
	_refresh()


func _refresh() -> void:
	if _money_lbl == null:
		return
	_money_lbl.text = Hud.money(Profile.money)
	_stash_lbl.text = UiKit.short_money(Profile.stash_value())
	_popup.visible = _sel != null and _page == "deploy"
	match _page:
		"deploy":
			_fill_slots()
			_pack_view.set_grid(Profile.pack)
			_safe_view.set_grid(Profile.safe)
			_pack_view.selected = _sel
			_safe_view.selected = _sel
			var bag = Profile.eq.bag
			var bag_name: String = Items.item_name(bag) if bag != null else "無背包"
			_pack_title.text = "%s（%d×%d，攜帶入局）" % [bag_name, Profile.pack.w, Profile.pack.h]
			_safe_title.text = "安全箱（%d×%d・永久保留）" % [Profile.safe.w, Profile.safe.h]
			if _sel != null:
				_detail(_popup_box)
			_eq_val.text = "¥ " + Hud.money(Profile.loadout_value())
			_diff_title.text = "難度・" + DIFF[Game.settings.difficulty]
			_diff_desc.text = "對手強度：" + DIFF_DESC[Game.settings.difficulty]
			_go_sub.text = "%s難度・20 分鐘" % DIFF[Game.settings.difficulty]
			_free_btn.visible = Profile.needs_free_kit()
		"stash":
			for k in _stash_chips:
				_stash_chips[k].button_pressed = k == _stash_filter
			_stash_view.filter = Callable() if _stash_filter == "all" else _match_filter
			_stash_view.set_grid(Profile.stash)
			_stash_view.selected = _sel
			for c in _stash_kv.get_children():
				c.queue_free()
			_kv(_stash_kv, "使用空間", "%d／%d 格" % [Items.grid_cells(Profile.stash), Profile.STASH_W * Profile.STASH_H])
			_kv(_stash_kv, "物品數", str(Profile.stash.items.size()))
			_kv(_stash_kv, "總價值", "¥ " + Hud.money(Items.grid_value(Profile.stash)))
			_detail(_stash_detail)
		"market":
			_fill_market()


# ---------------------------------------------------------------- raid report
func _show_result() -> void:
	var r := Game.last_result
	if r.is_empty():
		return
	Game.last_result = {}
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.75)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var p := UiKit.panel()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.custom_minimum_size = Vector2(1100, 0)
	shade.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiKit.label("撤離成功" if r.win else "行動失敗", 60, UiKit.ACCENT if r.win else Color(0.92, 0.3, 0.25)))
	if not r.win:
		v.add_child(UiKit.label("身上裝備與背包全部遺失，安全箱內物品已保留", 26, Color(1, 1, 1, 0.7)))
	var profit: int = r.get("profit", 0)
	var rows := [
		["攜帶入場", "¥" + Hud.money(r.get("start_value", 0))],
		["帶出價值", "¥" + Hud.money(r.get("extracted_value", 0))],
		["本局盈虧", ("+" if profit >= 0 else "−") + "¥" + Hud.money(absi(profit))],
		["擊殺／爆頭", "%d／%d" % [r.kills, r.headshots]],
		["命中率", "%d%%" % int(r.accuracy * 100.0)],
		["用時", "%d:%02d" % [int(r.time) / 60, int(r.time) % 60]],
	]
	for row in rows:
		var h := HBoxContainer.new()
		var a := UiKit.label(row[0], 30, Color(1, 1, 1, 0.65))
		a.custom_minimum_size.x = 260
		h.add_child(a)
		var col := UiKit.INK
		if row[0] == "本局盈虧":
			col = Color(0.4, 0.9, 0.5) if profit >= 0 else Color(0.95, 0.35, 0.3)
		h.add_child(UiKit.label(row[1], 30, col))
		v.add_child(h)
	var items: Array = r.get("items", [])
	if items.size() > 0:
		items.sort_custom(func(a, b): return a.v > b.v)
		v.add_child(UiKit.label("帶回的物品", 28, UiKit.ACCENT))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		v.add_child(flow)
		for i in mini(items.size(), 18):
			var it: Dictionary = items[i]
			var cell := PanelContainer.new()
			var col: Color = Items.RARITY_COLORS[clampi(Items.DEF[it.k].r, 0, 6)]
			cell.add_theme_stylebox_override("panel", UiKit._box(Color(col.r * 0.3, col.g * 0.3, col.b * 0.3, 0.9), col))
			var tr := TextureRect.new()
			tr.texture = Items.icon(it.k)
			tr.custom_minimum_size = Vector2(96, 64)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			cell.add_child(tr)
			flow.add_child(cell)
	var ok := UiKit.button("確定")
	ok.pressed.connect(shade.queue_free)
	v.add_child(ok)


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
