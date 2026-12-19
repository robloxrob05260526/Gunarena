extends Area3D
class_name Lootable
## A container the player searches for valuables (crate, safe, fallen soldier).
## Searching takes a moment; found items go into the backpack if there is room.

signal searched(container: Lootable)

const RARITY_COLORS := [Color(0.82, 0.82, 0.8), Color(0.35, 0.75, 0.4), Color(0.35, 0.6, 1.0), Color(0.75, 0.45, 1.0), Color(1.0, 0.72, 0.2)]
const RARITY_WEIGHTS := [52.0, 28.0, 13.0, 5.5, 1.5]

## name, value, rarity (0 common .. 4 legendary)
const ITEMS := [
	["繃帶", 600, 0], ["電池組", 1200, 0], ["工業零件", 1800, 0], ["罐頭口糧", 900, 0], ["電線束", 1400, 0],
	["加密隨身碟", 5200, 1], ["醫療針劑", 4300, 1], ["軍用無線電", 7600, 1], ["精密軸承", 6100, 1],
	["光學瞄準鏡", 13500, 2], ["筆記型電腦", 16800, 2], ["航海圖", 11200, 2],
	["金錶", 28000, 3], ["衛星通訊模組", 36000, 3], ["軍用硬碟", 31500, 3],
	["機密檔案箱", 72000, 4], ["金條", 95000, 4],
]

@export var kind := "crate"    # crate | safe | body | toolbox
var items: Array = []          # each: {name, value, rarity}
var search_time := 1.2
var opened := false
var prompt := "搜索"
var _marker: OmniLight3D


static func roll_item(min_rarity := 0) -> Dictionary:
	var total := 0.0
	for i in range(min_rarity, RARITY_WEIGHTS.size()):
		total += RARITY_WEIGHTS[i]
	var r := randf() * total
	var rarity := min_rarity
	for i in range(min_rarity, RARITY_WEIGHTS.size()):
		r -= RARITY_WEIGHTS[i]
		if r <= 0.0:
			rarity = i
			break
	var pool := ITEMS.filter(func(it): return it[2] == rarity)
	var it: Array = pool.pick_random()
	return {"name": it[0], "value": int(it[1] * randf_range(0.85, 1.15)), "rarity": it[2]}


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
	var n := 0
	var min_r := 0
	match kind:
		"crate":
			n = randi_range(2, 4)
			search_time = 1.4
		"toolbox":
			n = randi_range(1, 2)
			search_time = 0.9
		"safe":
			n = randi_range(2, 3)
			min_r = 2
			search_time = 3.0
			_marker = OmniLight3D.new()
			_marker.light_color = Color(1.0, 0.75, 0.3)
			_marker.omni_range = 2.5
			_marker.light_energy = 0.8
			_marker.position.y = 0.8
			add_child(_marker)
		"body":
			n = randi_range(1, 3)
			search_time = 1.6
	for i in n:
		items.append(Lootable.roll_item(min_r))
	_update_prompt()


func _update_prompt() -> void:
	var names := {"crate": "搜索箱子", "toolbox": "搜索工具箱", "safe": "破解保險箱", "body": "搜刮屍體"}
	prompt = names.get(kind, "搜索") if not opened or items.size() > 0 else "已搜空"


func interact(p: Player) -> void:
	if p.searching != null or (opened and items.is_empty()):
		return
	p.start_search(self)


## Called by the player when the search timer completes.
func finish_search(p: Player) -> Array:
	opened = true
	var taken := []
	while items.size() > 0 and p.backpack.size() < p.BACKPACK_SLOTS:
		var it: Dictionary = items.pop_front()
		p.backpack.append(it)
		taken.append(it)
	if _marker and items.is_empty():
		_marker.queue_free()
		_marker = null
	_update_prompt()
	searched.emit(self)
	return taken
