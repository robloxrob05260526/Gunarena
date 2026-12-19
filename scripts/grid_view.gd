extends Control
class_name GridView
## Draws an inventory grid (see Items) with item icons on rarity-tinted cells.
## Tapping an item emits item_pressed. Hidden (not yet searched) items show as
## dark cells; the one being searched gets a spinner.

signal item_pressed(item: Dictionary)

var grid: Dictionary = {}
var cell := 72.0
var selected = null
var searching = null      # item currently being revealed
var filter := Callable()  # items it rejects are drawn faded
var _spin := 0.0
var _press_pos := Vector2.ZERO
var _font: Font


func _init(p_grid: Dictionary = {}, p_cell := 72.0) -> void:
	grid = p_grid
	cell = p_cell
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_font = load("res://assets/fonts/Rajdhani-Bold.ttf")
	refresh()


func set_grid(g: Dictionary) -> void:
	grid = g
	refresh()


func refresh() -> void:
	if grid.is_empty():
		custom_minimum_size = Vector2.ZERO
	else:
		custom_minimum_size = Vector2(grid.w * cell, grid.h * cell)
	queue_redraw()


func _process(delta: float) -> void:
	if searching != null:
		_spin += delta * 6.0
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var pressed := false
	var released := false
	var pos := Vector2.ZERO
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = event.pressed
		released = not event.pressed
		pos = event.position
	elif event is InputEventScreenTouch:
		pressed = event.pressed
		released = not event.pressed
		pos = event.position
	if pressed:
		_press_pos = pos
		accept_event()
	elif released and pos.distance_to(_press_pos) < 30.0:
		var it = item_at(pos)
		if it != null:
			item_pressed.emit(it)
		accept_event()


func item_at(pos: Vector2):
	if grid.is_empty():
		return null
	var cx := int(pos.x / cell)
	var cy := int(pos.y / cell)
	for it in grid.items:
		if cx >= it.x and cx < it.x + Items.iw(it) and cy >= it.y and cy < it.y + Items.ih(it):
			return it
	return null


func _draw() -> void:
	if grid.is_empty():
		return
	var w: float = grid.w * cell
	var h: float = grid.h * cell
	draw_rect(Rect2(0, 0, w, h), Color("0f1213"))
	for x in range(grid.w + 1):
		draw_line(Vector2(x * cell, 0), Vector2(x * cell, h), Color(1, 1, 1, 0.045), 1.0)
	for y in range(grid.h + 1):
		draw_line(Vector2(0, y * cell), Vector2(w, y * cell), Color(1, 1, 1, 0.045), 1.0)
	draw_rect(Rect2(0, 0, w, h), Color("2b2e31"), false, 1.0)
	var font := get_theme_default_font()
	for it in grid.items:
		var r := Rect2(it.x * cell + 2, it.y * cell + 2, Items.iw(it) * cell - 4, Items.ih(it) * cell - 4)
		if it.get("hidden", false):
			draw_rect(r, Color(0.12, 0.13, 0.14, 0.95))
			draw_rect(r, Color(1, 1, 1, 0.12), false, 1.5)
			if it == searching:
				var c := r.get_center()
				draw_arc(c, minf(r.size.x, r.size.y) * 0.22, _spin, _spin + 4.2, 24, Color(1, 1, 1, 0.8), 3.0)
			else:
				draw_string(font, r.get_center() + Vector2(-20, 10), "?", HORIZONTAL_ALIGNMENT_CENTER, 40, 30, Color(1, 1, 1, 0.3))
			continue
		if filter.is_valid() and not filter.call(it):
			draw_rect(r, Color(1, 1, 1, 0.04))
			continue
		var col := Items.color(it)
		draw_rect(r, Color(col.r * 0.16 + 0.05, col.g * 0.16 + 0.055, col.b * 0.16 + 0.06, 1.0))
		draw_rect(r, Color(col.r, col.g, col.b, 0.35), false, 1.0)
		draw_rect(Rect2(r.position.x, r.end.y - 3, r.size.x, 3), col)
		var tex := Items.icon(it.k)
		if tex:
			var ts := tex.get_size()
			if it.rot:
				ts = Vector2(ts.y, ts.x)
			var sc := minf((r.size.x - 8) / ts.x, (r.size.y - 14) / ts.y)
			var sz := ts * sc
			var dst := Rect2(r.position + (r.size - sz) * 0.5 - Vector2(0, 4), sz)
			if it.rot:
				draw_set_transform(dst.get_center(), PI * 0.5, Vector2.ONE)
				draw_texture_rect(tex, Rect2(-Vector2(sz.y, sz.x) * 0.5, Vector2(sz.y, sz.x)), false)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_texture_rect(tex, dst, false)
		var d: Dictionary = Items.DEF[it.k]
		var tag := ""
		if d.t == "ammo":
			tag = "×%d" % int(it.n)
		else:
			tag = UiKit.short_money(Items.value(it))
		draw_string(_font, Vector2(r.end.x - 124, r.end.y - 8), tag, HORIZONTAL_ALIGNMENT_RIGHT, 120, 21, Color(1, 1, 1, 0.92))
		if d.has("dur"):
			var f := clampf(float(it.dur) / float(d.dur), 0.0, 1.0)
			draw_rect(Rect2(r.position.x + 5, r.end.y - 10, (r.size.x * 0.45) * f, 3), Color("93ab79"))
		if d.t == "ammo" or d.t == "helmet" or d.t == "armor":
			draw_string(_font, r.position + Vector2(5, 20), "Lv%d" % int(d.lv), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, col.lightened(0.3))
		if it == selected:
			draw_rect(r.grow(1), UiKit.ACCENT, false, 3.0)
