extends Control
class_name Menu
## Lobby: gear up and deploy, manage the stash, buy and sell at the market,
## settings, credits and the after-raid report.

signal start_requested

const DIFF := ["新兵", "老兵", "精英"]
const QUALITY := ["流暢", "均衡", "高畫質", "極致（需重啟）"]
const CELL := 76.0

var _settings: Control
var _credits: Control
var _pages := {}
var _tabs := {}
var _page := "deploy"
var _money_lbl: Label
var _toast: Label
var _toast_t := 0.0

# deploy page
var _eq_box: VBoxContainer
var _pack_view: GridView
var _safe_view: GridView
var _pack_title: Label
var _safe_title: Label
var _deploy_detail: VBoxContainer
var _loadout_lbl: Label
var _diff_btn: Button
var _free_btn: Button
# stash page
var _stash_view: GridView
var _stash_detail: VBoxContainer
var _stash_title: Label
# market page
var _market_list: VBoxContainer
var _market_cat := "gun"
var _market_chips := {}

var _sel = null
var _sel_from := ""   # stash | pack | safe | eq
var _sel_slot := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# the parent is a plain Node, so anchors have nothing to follow: track the viewport
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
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
		tr.modulate = Color(0.32, 0.33, 0.35)
		add_child(tr)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 56)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	margin.add_child(v)
	_build_top_bar(v)
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	_pages.deploy = _build_deploy()
	_pages.stash = _build_stash()
	_pages.market = _build_market()
	for k in _pages:
		_pages[k].set_anchors_preset(Control.PRESET_FULL_RECT)
		body.add_child(_pages[k])
	_toast = UiKit.label("", 30, UiKit.ACCENT)
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y -= 90
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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


func _build_top_bar(parent: Control) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	parent.add_child(h)
	var title := UiKit.label("GUNARENA", 56, UiKit.INK)
	title.add_theme_font_override("font", load("res://assets/fonts/Rajdhani-Bold.ttf"))
	title.custom_minimum_size.x = 300
	h.add_child(title)
	for t in [["deploy", "整備出擊"], ["stash", "倉庫"], ["market", "交易行"]]:
		var b := UiKit.button(t[1], 210)
		b.custom_minimum_size.y = 72
		b.toggle_mode = true
		var id: String = t[0]
		b.pressed.connect(func(): _show_page(id))
		_tabs[id] = b
		h.add_child(b)
	var set_btn := UiKit.button("設定", 150)
	set_btn.custom_minimum_size.y = 72
	set_btn.pressed.connect(func(): _settings.visible = true)
	h.add_child(set_btn)
	var cred := UiKit.button("素材來源", 190)
	cred.custom_minimum_size.y = 72
	cred.pressed.connect(func(): _credits.visible = true)
	h.add_child(cred)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sp)
	_money_lbl = UiKit.label("", 40, UiKit.ACCENT)
	_money_lbl.add_theme_font_override("font", load("res://assets/fonts/Rajdhani-Bold.ttf"))
	h.add_child(_money_lbl)
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		var quit := UiKit.button("離開", 130)
		quit.custom_minimum_size.y = 72
		quit.pressed.connect(func(): get_tree().quit())
		h.add_child(quit)


func _show_page(id: String) -> void:
	_page = id
	_sel = null
	for k in _pages:
		_pages[k].visible = k == id
		_tabs[k].button_pressed = k == id
	_refresh()


func _panel_box(parent: Control, min_w := 0.0) -> VBoxContainer:
	var p := UiKit.panel()
	p.custom_minimum_size.x = min_w
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	return v


# ---------------------------------------------------------------- deploy page
func _build_deploy() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	var c1 := _panel_box(h, 520)
	c1.add_child(UiKit.label("身上裝備", 32, UiKit.ACCENT))
	_eq_box = VBoxContainer.new()
	_eq_box.add_theme_constant_override("separation", 8)
	c1.add_child(_eq_box)
	var c2 := _panel_box(h)
	_pack_title = UiKit.label("背包", 30)
	c2.add_child(_pack_title)
	_pack_view = GridView.new({}, CELL)
	_pack_view.item_pressed.connect(func(it): _select(it, "pack"))
	c2.add_child(_pack_view)
	_safe_title = UiKit.label("安全箱", 28, Color(0.5, 0.85, 0.6))
	c2.add_child(_safe_title)
	_safe_view = GridView.new({}, CELL)
	_safe_view.item_pressed.connect(func(it): _select(it, "safe"))
	c2.add_child(_safe_view)
	var c3 := VBoxContainer.new()
	c3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c3.add_theme_constant_override("separation", 16)
	h.add_child(c3)
	var dp := UiKit.panel()
	dp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c3.add_child(dp)
	_deploy_detail = VBoxContainer.new()
	_deploy_detail.add_theme_constant_override("separation", 10)
	dp.add_child(_deploy_detail)
	var go := _panel_box(c3)
	go.add_child(UiKit.label("港區突襲　·　20 分鐘　·　3 個撤離點", 28))
	_loadout_lbl = UiKit.label("", 26, Color(1, 1, 1, 0.7))
	go.add_child(_loadout_lbl)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	go.add_child(row)
	_diff_btn = UiKit.button("", 260)
	_diff_btn.pressed.connect(func():
		Game.set_setting("difficulty", (Game.settings.difficulty + 1) % 3)
		_refresh())
	row.add_child(_diff_btn)
	var ammo := UiKit.button("自動補彈", 240)
	ammo.pressed.connect(func(): toast(Profile.auto_ammo()))
	row.add_child(ammo)
	_free_btn = UiKit.button("領取免費應急裝備")
	_free_btn.pressed.connect(func():
		Profile.give_free_kit()
		toast("已領取 AKM 與 90 發子彈"))
	go.add_child(_free_btn)
	var start := UiKit.button("開始行動")
	start.custom_minimum_size.y = 100
	start.add_theme_font_size_override("font_size", 40)
	start.pressed.connect(_deploy)
	go.add_child(start)
	return h


func _deploy() -> void:
	if Profile.guns().is_empty():
		toast("至少要帶一把槍（倉庫裡點槍→裝備）")
		return
	var no_ammo := []
	for g in Profile.guns():
		if Items.ammo_count(Profile.pack, Items.DEF[g.k].cal) == 0 and int(g.get("lm", 0)) == 0:
			no_ammo.append(Items.item_name(g))
	if no_ammo.size() > 0:
		toast("%s 沒有子彈，先按「自動補彈」" % "、".join(no_ammo))
		return
	start_requested.emit()


func _fill_eq() -> void:
	for c in _eq_box.get_children():
		c.queue_free()
	for slot in Profile.SLOTS:
		var it = Profile.eq[slot]
		var b := Button.new()
		b.custom_minimum_size = Vector2(480, 96)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 26)
		b.expand_icon = true
		b.icon = Items.icon(it.k) if it != null else null
		var txt: String = Profile.SLOT_NAMES[slot] + "\n" + (Items.item_name(it) if it != null else "（空）")
		if it != null and it.has("dur"):
			txt += "　%d/%d" % [ceili(float(it.dur)), int(Items.DEF[it.k].dur)]
		b.text = txt
		var col: Color = Items.color(it) if it != null else Color(1, 1, 1, 0.1)
		b.add_theme_stylebox_override("normal", UiKit._box(Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.85), col if it != null else Color(1, 1, 1, 0.1)))
		b.add_theme_stylebox_override("hover", UiKit._box(Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, 0.9), UiKit.ACCENT))
		b.add_theme_color_override("font_hover_color", UiKit.INK)
		b.add_theme_color_override("font_pressed_color", UiKit.INK)
		if it != null:
			var s: String = slot
			b.pressed.connect(func():
				_sel_slot = s
				_select(it, "eq"))
		else:
			b.pressed.connect(func(): toast("到倉庫點選物品後按「裝備」"))
		_eq_box.add_child(b)


# ---------------------------------------------------------------- stash page
func _build_stash() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	var c1 := _panel_box(h)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	c1.add_child(top)
	_stash_title = UiKit.label("倉庫", 30)
	_stash_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_stash_title)
	var sort := UiKit.button("整理", 140)
	sort.custom_minimum_size.y = 64
	sort.pressed.connect(func():
		Profile.overflow(Items.regrid(Profile.stash, Profile.STASH_W, Profile.STASH_H))
		Profile.save())
	top.add_child(sort)
	var sell_all := UiKit.button("賣出全部收藏品", 300)
	sell_all.custom_minimum_size.y = 64
	sell_all.pressed.connect(_sell_all_loot)
	top.add_child(sell_all)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(Profile.STASH_W * CELL + 24, 0)
	c1.add_child(sc)
	_stash_view = GridView.new({}, CELL)
	_stash_view.item_pressed.connect(func(it): _select(it, "stash"))
	sc.add_child(_stash_view)
	var dp := UiKit.panel()
	dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(dp)
	_stash_detail = VBoxContainer.new()
	_stash_detail.add_theme_constant_override("separation", 10)
	dp.add_child(_stash_detail)
	return h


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
const MARKET_NAMES := {"gun": "武器", "ammo": "彈藥", "helmet": "頭盔", "armor": "護甲", "bag": "背包", "med": "醫療與投擲", "safe": "安全箱"}


func _build_market() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 10)
	v.add_child(chips)
	for k in MARKET:
		var b := UiKit.button(MARKET_NAMES[k], 180)
		b.custom_minimum_size.y = 66
		b.toggle_mode = true
		var id: String = k
		b.pressed.connect(func():
			_market_cat = id
			_refresh())
		_market_chips[k] = b
		chips.add_child(b)
	var p := UiKit.panel()
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(p)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	_market_list = VBoxContainer.new()
	_market_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_list.add_theme_constant_override("separation", 10)
	sc.add_child(_market_list)
	return v


func _fill_market() -> void:
	for c in _market_list.get_children():
		c.queue_free()
	for k in _market_chips:
		_market_chips[k].button_pressed = k == _market_cat
	if _market_cat == "safe":
		var lv := Profile.safe_level
		var cur: Array = Profile.SAFE_SIZES[lv]
		var txt := "目前安全箱 %d×%d" % [cur[0], cur[1]]
		if lv + 1 < Profile.SAFE_SIZES.size():
			var nx: Array = Profile.SAFE_SIZES[lv + 1]
			var up := func():
				var e := Profile.upgrade_safe()
				toast(e if e != "" else "安全箱已擴充")
			_market_row("ar", "安全箱擴充 → %d×%d" % [nx[0], nx[1]], txt + "。陣亡時安全箱內的物品不會遺失。", nx[2], up, true)
		else:
			_market_list.add_child(UiKit.label(txt + "（已是最大）", 28))
		return
	var keys: Array = MARKET[_market_cat]
	if _market_cat == "ammo":
		keys = []
		for g in Profile.guns():
			if not keys.has(Items.DEF[g.k].cal):
				keys.append(Items.DEF[g.k].cal)
		for c in Items.CAL:
			if not keys.has(c):
				keys.append(c)
		var ammo_keys := []
		for c in keys:
			for lv in range(1, 6):
				ammo_keys.append(Items.ammo_key(c, lv))
		keys = ammo_keys
	for k in keys:
		var d: Dictionary = Items.DEF[k]
		var price: int = d.price * (int(d.st) if d.t == "ammo" else 1)
		var nm: String = d.n + ("　×%d" % int(d.st) if d.t == "ammo" else "")
		var key: String = k
		var cb := func():
			var e := Profile.buy(key)
			if e == "":
				Sfx.play("pickup", -6.0)
			toast(e if e != "" else "已購買 %s，放入倉庫" % d.n)
		_market_row(k, nm, d.get("d", ""), price, cb, false)


func _market_row(k: String, nm: String, desc: String, price: int, cb: Callable, no_icon: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.custom_minimum_size.y = 104
	var bg := PanelContainer.new()
	bg.add_theme_stylebox_override("panel", UiKit._box(Color(0.09, 0.1, 0.11, 0.85), Color(1, 1, 1, 0.06)))
	bg.add_child(row)
	_market_list.add_child(bg)
	var tr := TextureRect.new()
	tr.texture = null if no_icon else Items.icon(k)
	tr.custom_minimum_size = Vector2(200, 96)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(tr)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(tv)
	var col: Color = UiKit.INK if no_icon else Items.RARITY_COLORS[Items.DEF[k].r].lightened(0.25)
	tv.add_child(UiKit.label(nm, 28, col))
	var dl := UiKit.label(desc, 21, Color(1, 1, 1, 0.55))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(dl)
	var pl := UiKit.label("¥" + Hud.money(price), 32, UiKit.ACCENT)
	pl.add_theme_font_override("font", load("res://assets/fonts/Rajdhani-Bold.ttf"))
	pl.custom_minimum_size.x = 180
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pl)
	var b := UiKit.button("購買", 160)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = Profile.money < price
	b.pressed.connect(cb)
	row.add_child(b)


# ---------------------------------------------------------------- selection and actions
func _select(it: Dictionary, from: String) -> void:
	_sel = it
	_sel_from = from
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
		box.add_child(UiKit.label("點選物品查看詳情", 26, Color(1, 1, 1, 0.5)))
		return
	var it: Dictionary = _sel
	var d: Dictionary = Items.DEF[it.k]
	var tr := TextureRect.new()
	tr.texture = Items.icon(it.k)
	tr.custom_minimum_size = Vector2(380, 160)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(tr)
	box.add_child(UiKit.label(d.n, 32, Items.color(it).lightened(0.2)))
	var info := "%s　價值 ¥%s　出售 ¥%s" % [Items.RARITY_NAMES[clampi(d.r, 0, 6)], Hud.money(Items.value(it)), Hud.money(Items.sell_value(it))]
	box.add_child(UiKit.label(info, 23, Color(1, 1, 1, 0.75)))
	var extra := ""
	if d.t == "ammo":
		extra = "數量 %d／%d" % [int(it.n), int(d.st)]
	elif it.has("dur"):
		extra = "耐久 %d／%d" % [ceili(float(it.dur)), int(d.dur)]
	elif d.t == "gun":
		var wd := WeaponManager.def_for(it)
		extra = "%s 口徑　傷害 %d　射速 %d　彈匣 %d" % [Items.CAL[d.cal][1], int(wd.damage), int(wd.rpm), int(wd.mag)]
	if extra != "":
		box.add_child(UiKit.label(extra, 23, Color(1, 1, 1, 0.75)))
	var desc := UiKit.label(d.get("d", ""), 22, Color(1, 1, 1, 0.6))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 400
	box.add_child(desc)
	var acts := []
	var g := _grid_of(_sel_from)
	match _sel_from:
		"stash":
			if d.has("slot"):
				acts.append(["裝備", func(): _act(Profile.equip(it, g), "倉庫空間不足")])
			acts.append(["放入背包", func(): _act(Profile.move(it, g, Profile.pack), "背包空間不足")])
			acts.append(["放入安全箱", func(): _act(Profile.move(it, g, Profile.safe), "安全箱空間不足")])
			acts.append(["出售 ¥" + Hud.money(Items.sell_value(it)), func(): _sell(it, g)])
		"pack", "safe":
			acts.append(["放回倉庫", func(): _act(Profile.move(it, g, Profile.stash), "倉庫空間不足")])
			if d.has("slot"):
				acts.append(["裝備", func(): _act(Profile.equip(it, g), "倉庫空間不足")])
			acts.append(["出售 ¥" + Hud.money(Items.sell_value(it)), func(): _sell(it, g)])
		"eq":
			acts.append(["卸下放回倉庫", func(): _act(Profile.unequip(_sel_slot), "倉庫空間不足")])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for a in acts:
		var b := UiKit.button(a[0], 250)
		b.custom_minimum_size.y = 74
		b.add_theme_font_size_override("font_size", 27)
		b.pressed.connect(a[1])
		grid.add_child(b)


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
	_money_lbl.text = "¥ " + Hud.money(Profile.money)
	match _page:
		"deploy":
			_fill_eq()
			_pack_view.set_grid(Profile.pack)
			_safe_view.set_grid(Profile.safe)
			_pack_view.selected = _sel
			_safe_view.selected = _sel
			_pack_title.text = "背包　%d/%d 格　¥%s" % [Items.grid_cells(Profile.pack), Profile.pack.w * Profile.pack.h, Hud.money(Items.grid_value(Profile.pack))]
			_safe_title.text = "安全箱（陣亡不會遺失）　%d×%d" % [Profile.safe.w, Profile.safe.h]
			_detail(_deploy_detail)
			_loadout_lbl.text = "攜帶裝備價值 ¥%s　　倉庫資產 ¥%s\n出擊 %d 次　撤離 %d 次　擊殺 %d" % [Hud.money(Profile.loadout_value()), Hud.money(Profile.stash_value()), Profile.raids, Profile.extracts, Profile.kills]
			_diff_btn.text = "難度：" + DIFF[Game.settings.difficulty]
			_free_btn.visible = Profile.needs_free_kit()
		"stash":
			_stash_view.set_grid(Profile.stash)
			_stash_view.selected = _sel
			_stash_title.text = "倉庫　%d/%d 格　資產 ¥%s" % [Items.grid_cells(Profile.stash), Profile.STASH_W * Profile.STASH_H, Hud.money(Items.grid_value(Profile.stash))]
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
