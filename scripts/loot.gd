extends Area3D
class_name Lootable
## A searchable container (crate, toolbox, safe, fallen soldier). Opening it
## shows its grid; items start hidden and are revealed one at a time while the
## player keeps the panel open, rarer items taking longer.

signal searched(container: Lootable)

@export var kind := "crate"    # level spot kind: crate | toolbox | safe | body
var ctype := "weapon"          # Items.CONTAINERS key
var grid := {}
var extra: Array = []          # items added before _ready (soldier's gear)
var opened := false
var prompt := "搜索"
var reveal_left := 0.0         # time until the next hidden item is revealed
var _marker: OmniLight3D


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	monitorable = true
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.4, 1.4, 1.4)
	cs.shape = sh
	cs.position.y = 0.6
	add_child(cs)
	match kind:
		"crate":
			ctype = ["weapon", "weapon", "med", "drawer"].pick_random()
		"toolbox":
			ctype = "tool" if randf() < 0.7 else "pc"
		"safe":
			ctype = "safe"
		"body":
			ctype = "body"
	var cals := []
	var p := get_tree().get_first_node_in_group("player")
	if p:
		for it in p.weapons.guns:
			cals.append(Items.DEF[it.k].cal)
	var c: Dictionary = Items.CONTAINERS[ctype]
	grid = Items.grid_new(c.w, c.h)
	for it in extra:
		it.hidden = true
		while not Items.auto_place(grid, it):
			grid.h += 1
	for it in Items.roll_container(ctype, cals).items:
		it.hidden = true
		Items.auto_place(grid, it)
	if ctype == "safe":
		_marker = OmniLight3D.new()
		_marker.light_color = Color(1.0, 0.75, 0.3)
		_marker.omni_range = 2.5
		_marker.light_energy = 0.8
		_marker.position.y = 0.8
		add_child(_marker)
	_update_prompt()


func title() -> String:
	return Items.CONTAINERS[ctype].name


func _update_prompt() -> void:
	var verbs := {"weapon": "搜索武器箱", "med": "搜索醫療箱", "drawer": "搜索抽屜櫃", "tool": "搜索工具箱", "pc": "拆電腦主機", "safe": "破解保險箱", "body": "搜刮遺體"}
	prompt = verbs.get(ctype, "搜索") if not opened or grid.items.size() > 0 else "已搜空"


func interact(p: Player) -> void:
	if p.searching != null:
		return
	if not opened:
		opened = true
		reveal_left = Items.CONTAINERS[ctype].time
	p.start_search(self)


func next_hidden() -> Dictionary:
	for it in grid.items:
		if it.get("hidden", false):
			return it
	return {}


## Called every frame while the panel is open; returns a newly revealed item.
func tick_search(delta: float) -> Dictionary:
	var nxt := next_hidden()
	if nxt.is_empty():
		return {}
	reveal_left -= delta
	if reveal_left > 0.0:
		return {}
	nxt.erase("hidden")
	var after := next_hidden()
	reveal_left = Items.search_time(after) if not after.is_empty() else 0.0
	if _marker and next_hidden().is_empty() and grid.items.is_empty():
		_marker.queue_free()
		_marker = null
	return nxt


func on_changed() -> void:
	_update_prompt()
	if _marker and grid.items.is_empty():
		_marker.queue_free()
		_marker = null
	searched.emit(self)
