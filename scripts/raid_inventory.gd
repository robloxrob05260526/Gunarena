extends CanvasLayer
class_name RaidInventory
## In-raid inventory: the open container (or your gear), backpack and safe box.
## Tap an item to see it and act on it: take, stash in the safe box, use,
## equip or drop. The world keeps running while this is open.

var m: Match
var container: Lootable = null
var root: Control
var left_title: Label
var left_box: VBoxContainer
var cont_view: GridView
var pack_view: GridView
var safe_view: GridView
var pack_title: Label
var detail: VBoxContainer
var take_all: Button
var sel = null
var sel_from := ""    # cont | pack | safe | eq
var sel_slot := ""


func _ready() -> void:
	layer = 7
	process_mode = Node.PROCESS_MODE_PAUSABLE
	root = ColorRect.new()
	(root as ColorRect).color = Color(0.02, 0.025, 0.03, 0.86)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	root.add_child(margin)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 34)
	margin.add_child(cols)
	# left: container or equipment
	left_box = VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 10)
	left_box.custom_minimum_size.x = 520
	cols.add_child(left_box)
	var lt := HBoxContainer.new()
	left_box.add_child(lt)
	left_title = UiKit.label("", 34, UiKit.ACCENT)
	left_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lt.add_child(left_title)
	take_all = _small_button("全部拿取", func(): _take_all())
	lt.add_child(take_all)
	var cs := ScrollContainer.new()
	cs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_box.add_child(cs)
	var cv := VBoxContainer.new()
	cs.add_child(cv)
	cont_view = GridView.new({}, 84.0)
	cont_view.item_pressed.connect(func(it): _select(it, "cont"))
	cv.add_child(cont_view)
	_eq_box = VBoxContainer.new()
	_eq_box.add_theme_constant_override("separation", 8)
	cv.add_child(_eq_box)
	# middle: backpack + safe box
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 10)
	cols.add_child(mid)
	pack_title = UiKit.label("背包", 30)
	mid.add_child(pack_title)
	pack_view = GridView.new({}, 84.0)
	pack_view.item_pressed.connect(func(it): _select(it, "pack"))
	mid.add_child(pack_view)
	mid.add_child(UiKit.label("安全箱（陣亡不會遺失）", 26, Color(0.5, 0.85, 0.6)))
	safe_view = GridView.new({}, 84.0)
	safe_view.item_pressed.connect(func(it): _select(it, "safe"))
	mid.add_child(safe_view)
	# right: details
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	cols.add_child(right)
	var close := _small_button("關閉 ✕", func(): m.close_inventory())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(close)
	detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 10)
	right.add_child(detail)
	visible = false


var _eq_box: VBoxContainer


func _small_button(text: String, cb: Callable) -> Button:
	var b := UiKit.button(text, 200)
	b.custom_minimum_size.y = 72
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(cb)
	return b


func open(c: Lootable) -> void:
	container = c
	visible = true
	sel = null
	refresh()


func close() -> void:
	visible = false
	container = null


func refresh() -> void:
	var p := m.player
	pack_view.set_grid(p.pack)
	safe_view.set_grid(p.safe)
	pack_title.text = "背包　¥%s　%d/%d 格" % [Hud.money(Items.grid_value(p.pack)), Items.grid_cells(p.pack), p.pack.w * p.pack.h]
	for c in _eq_box.get_children():
		c.queue_free()
	if container and is_instance_valid(container):
		left_title.text = container.title()
		cont_view.set_grid(container.grid)
		cont_view.visible = true
		take_all.visible = true
	else:
		left_title.text = "身上裝備"
		cont_view.set_grid({})
		cont_view.visible = false
		take_all.visible = false
		_fill_equipment()
	for v in [cont_view, pack_view, safe_view]:
		v.selected = sel
		v.queue_redraw()
	_show_detail()


func _fill_equipment() -> void:
	var p := m.player
	var rows := []
	for i in p.weapons.guns.size():
		rows.append([Profile.SLOT_NAMES["main" if i == 0 else "main2"], p.weapons.guns[i], "main" if i == 0 else "main2"])
	rows.append(["頭盔", p.helmet, "helmet"])
	rows.append(["護甲", p.armor, "armor"])
	rows.append(["背包", Profile.eq.bag, "bag"])
	for r in rows:
		var b := Button.new()
		b.custom_minimum_size = Vector2(500, 86)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 26)
		b.icon = Items.icon(r[1].k) if r[1] != null else null
		b.expand_icon = true
		var txt: String = r[0] + "：" + (Items.item_name(r[1]) if r[1] != null else "無")
		if r[1] != null and r[1].has("dur"):
			txt += "　%d/%d" % [ceili(float(r[1].dur)), int(Items.DEF[r[1].k].dur)]
		b.text = txt
		b.add_theme_stylebox_override("normal", UiKit._box(Color(0.08, 0.09, 0.1, 0.8), Color(1, 1, 1, 0.1)))
		if r[1] != null:
			var it: Dictionary = r[1]
			var slot: String = r[2]
			b.pressed.connect(func():
				sel_slot = slot
				_select(it, "eq"))
		_eq_box.add_child(b)


func _select(it: Dictionary, from: String) -> void:
	if it.get("hidden", false):
		return
	sel = it
	sel_from = from
	Sfx.play("ui_click", -8.0)
	refresh()


func _show_detail() -> void:
	for c in detail.get_children():
		c.queue_free()
	if sel == null:
		detail.add_child(UiKit.label("點選物品查看", 26, Color(1, 1, 1, 0.5)))
		return
	var it: Dictionary = sel
	var d: Dictionary = Items.DEF[it.k]
	var tr := TextureRect.new()
	tr.texture = Items.icon(it.k)
	tr.custom_minimum_size = Vector2(360, 170)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail.add_child(tr)
	detail.add_child(UiKit.label(d.n, 32, Items.color(it).lightened(0.2)))
	var info := "%s　¥%s" % [Items.RARITY_NAMES[clampi(d.r, 0, 6)], Hud.money(Items.value(it))]
	if d.t == "ammo":
		info += "　×%d" % int(it.n)
	if it.has("dur"):
		info += "　耐久 %d/%d" % [ceili(float(it.dur)), int(d.dur)]
	detail.add_child(UiKit.label(info, 24, Color(1, 1, 1, 0.75)))
	var desc := UiKit.label(d.get("d", ""), 22, Color(1, 1, 1, 0.6))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 420
	detail.add_child(desc)
	var p := m.player
	var acts := []
	match sel_from:
		"cont":
			acts.append(["拿取", func(): _move_to(p.pack, "背包已滿")])
			if d.t in ["helmet", "armor", "bag"] or (d.t == "gun" and p.weapons.guns.size() < 2):
				acts.append(["直接裝備", func(): _equip_from(container.grid)])
			acts.append(["放入安全箱", func(): _move_to(p.safe, "安全箱已滿")])
		"pack":
			if d.t == "med":
				acts.append(["使用", func(): _use()])
			if d.t in ["helmet", "armor", "bag"] or (d.t == "gun" and p.weapons.guns.size() < 2):
				acts.append(["裝備", func(): _equip_from(p.pack)])
			acts.append(["放入安全箱", func(): _move_to(p.safe, "安全箱已滿")])
			if container:
				acts.append(["放進箱子", func(): _move_to(container.grid, "箱子放不下")])
			else:
				acts.append(["丟棄", func(): _drop()])
		"safe":
			acts.append(["移到背包", func(): _move_to(p.pack, "背包已滿")])
		"eq":
			if sel_slot in ["helmet", "armor", "main2"] or (sel_slot == "main" and p.weapons.guns.size() > 1):
				acts.append(["卸下放入背包", func(): _unequip_to_pack()])
	for a in acts:
		detail.add_child(_small_button(a[0], a[1]))


func _grid_of(from: String) -> Dictionary:
	match from:
		"cont":
			return container.grid
		"pack":
			return m.player.pack
		"safe":
			return m.player.safe
	return {}


func _move_to(to: Dictionary, full_msg: String) -> void:
	var from := _grid_of(sel_from)
	Items.grid_remove(from, sel)
	if not Items.auto_place(to, sel):
		Items.auto_place(from, sel)
		m.hud.kill_feed(full_msg, Hud.RED)
		Sfx.play("dry_fire", -8.0)
		return
	Sfx.play("pickup", -6.0)
	if sel_from == "cont":
		m.on_item_taken(sel)
	_after_change()


func _take_all() -> void:
	if container == null:
		return
	var full := false
	for it in container.grid.items.duplicate():
		if it.get("hidden", false):
			continue
		Items.grid_remove(container.grid, it)
		if Items.auto_place(m.player.pack, it):
			m.on_item_taken(it)
		else:
			Items.auto_place(container.grid, it)
			full = true
	if full:
		m.hud.kill_feed("背包已滿", Hud.RED)
	Sfx.play("pickup", -5.0)
	_after_change()


func _use() -> void:
	m.player.start_heal(sel)
	m.close_inventory()


func _equip_from(from: Dictionary) -> void:
	var msg := m.equip_in_raid(sel, from)
	if msg != "":
		m.hud.kill_feed(msg, Hud.RED)
	else:
		Sfx.play("weapon_switch", -6.0)
	_after_change()


func _unequip_to_pack() -> void:
	var msg := m.unequip_in_raid(sel_slot)
	if msg != "":
		m.hud.kill_feed(msg, Hud.RED)
	_after_change()


func _drop() -> void:
	Items.grid_remove(m.player.pack, sel)
	m.drop_items([sel])
	_after_change()


func _after_change() -> void:
	sel = null
	if container and is_instance_valid(container):
		container.on_changed()
	refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	if Input.is_action_just_pressed("inventory") or Input.is_action_just_pressed("pause"):
		m.close_inventory()
		return
	if container and is_instance_valid(container):
		cont_view.searching = container.next_hidden() if not container.next_hidden().is_empty() else null
		var got := container.tick_search(delta)
		if not got.is_empty():
			var r := Items.rarity(got)
			Sfx.play("objective" if r >= 4 else "pickup", -8.0 if r < 4 else -3.0)
			cont_view.queue_redraw()
