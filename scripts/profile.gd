extends Node
## The player's persistent account: money, stash, equipped gear, backpack and
## safe box. What is worn and carried goes into a raid; dying loses all of it
## except the safe box, extracting brings everything home.

signal changed

const PATH := "user://profile.json"
const STASH_W := 10
const STASH_H := 16
const SLOTS := ["main", "main2", "helmet", "armor", "bag"]
const SLOT_NAMES := {"main": "主武器", "main2": "副武器", "helmet": "頭盔", "armor": "護甲", "bag": "背包"}
## safe box sizes and their upgrade prices
const SAFE_SIZES := [[2, 1, 0], [2, 2, 90000], [3, 2, 240000], [3, 3, 600000]]

var money := 0
var stash := {}
var pack := {}
var safe := {}
var safe_level := 0
var eq := {}
var raids := 0
var extracts := 0
var kills := 0
var last_raid := {}


func _ready() -> void:
	load_profile()


func fresh() -> void:
	money = 60000
	safe_level = 0
	stash = Items.grid_new(STASH_W, STASH_H)
	safe = Items.grid_new(2, 1)
	eq = {"main": Items.make("k47"), "main2": null, "helmet": Items.make("h1"), "armor": Items.make("a1"), "bag": Items.make("b1")}
	pack = Items.grid_new(3, 2)
	Items.ammo_add(pack, "762x39", 2, 90)
	Items.auto_place(pack, Items.make("band"))
	Items.auto_place(pack, Items.make("band"))
	for k in ["ar", "a2", "h2", "ifak", "ifak", "gren", "gren", "med", "screw", "battery", "hdd"]:
		Items.auto_place(stash, Items.make(k))
	Items.ammo_add(stash, "556", 2, 120)
	Items.ammo_add(stash, "762x39", 3, 60)
	raids = 0
	extracts = 0
	kills = 0


func load_profile() -> void:
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		fresh()
		save()
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		fresh()
		save()
		return
	money = int(data.get("money", 0))
	safe_level = int(data.get("safe_level", 0))
	stash = _grid(data.get("stash"), STASH_W, STASH_H)
	var sz: Array = SAFE_SIZES[clampi(safe_level, 0, SAFE_SIZES.size() - 1)]
	safe = _grid(data.get("safe"), sz[0], sz[1])
	eq = {}
	var e: Dictionary = data.get("eq", {})
	for s in SLOTS:
		eq[s] = _item(e.get(s))
	var bag := bag_size()
	pack = _grid(data.get("pack"), bag.x, bag.y)
	raids = int(data.get("raids", 0))
	extracts = int(data.get("extracts", 0))
	kills = int(data.get("kills", 0))


func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"money": money, "safe_level": safe_level, "stash": stash, "safe": safe, "eq": eq, "pack": pack,
		"raids": raids, "extracts": extracts, "kills": kills,
	}))
	changed.emit()


## JSON turns every number into a float: put the integers back.
func _item(v) -> Variant:
	if typeof(v) != TYPE_DICTIONARY or not Items.DEF.has(v.get("k", "")):
		return null
	var it: Dictionary = v
	it.x = int(it.get("x", 0))
	it.y = int(it.get("y", 0))
	it.rot = bool(it.get("rot", false))
	for key in ["n", "v", "lm", "amT"]:
		if it.has(key):
			it[key] = int(it[key])
	it.erase("hidden")
	return it


func _grid(v, w: int, h: int) -> Dictionary:
	var g := Items.grid_new(w, h)
	if typeof(v) != TYPE_DICTIONARY:
		return g
	var left := []
	for raw in v.get("items", []):
		var it = _item(raw)
		if it == null:
			continue
		if Items.fits(g, it.x, it.y, Items.iw(it), Items.ih(it)):
			g.items.append(it)
		else:
			left.append(it)
	for it in left:
		Items.auto_place(g, it)
	return g


func bag_size() -> Vector2i:
	var b = eq.get("bag")
	if b == null:
		return Vector2i(2, 1)
	return Vector2i(Items.DEF[b.k].cw, Items.DEF[b.k].ch)


## Value of everything that would be lost on death.
func loadout_value() -> int:
	var v := Items.grid_value(pack)
	for s in SLOTS:
		if eq[s] != null:
			v += Items.value(eq[s])
	return v


func stash_value() -> int:
	return Items.grid_value(stash) + Items.grid_value(safe)


func guns() -> Array:
	var out := []
	for s in ["main", "main2"]:
		if eq[s] != null:
			out.append(eq[s])
	return out


# ---------------------------------------------------------------- lobby actions
## Puts what does not fit in the stash up for sale; returns the money made.
func overflow(items: Array) -> int:
	var sold := 0
	for it in items:
		if not Items.auto_place(stash, it):
			sold += Items.sell_value(it)
	money += sold
	return sold


func slot_for(it: Dictionary) -> String:
	var s: String = Items.DEF[it.k].get("slot", "")
	if s == "main" and eq.main != null and eq.main2 == null:
		return "main2"
	return s


## Equips an item from a grid; the previous one goes back to the stash.
func equip(it: Dictionary, from: Dictionary, slot := "") -> bool:
	if slot == "":
		slot = slot_for(it)
	if slot == "":
		return false
	Items.grid_remove(from, it)
	var prev = eq[slot]
	eq[slot] = it
	if prev != null and not Items.auto_place(stash, prev):
		eq[slot] = prev
		Items.auto_place(from, it)
		return false
	if slot == "bag":
		_rebuild_pack()
	save()
	return true


func unequip(slot: String) -> bool:
	var it = eq[slot]
	if it == null or not Items.auto_place(stash, it):
		return false
	eq[slot] = null
	if slot == "bag":
		_rebuild_pack()
	save()
	return true


func _rebuild_pack() -> void:
	var s := bag_size()
	overflow(Items.regrid(pack, s.x, s.y))


func move(it: Dictionary, from: Dictionary, to: Dictionary) -> bool:
	if from == to:
		return false
	Items.grid_remove(from, it)
	if Items.auto_place(to, it):
		save()
		return true
	Items.auto_place(from, it)
	return false


func sell(it: Dictionary, from: Dictionary) -> int:
	var v := Items.sell_value(it)
	Items.grid_remove(from, it)
	money += v
	save()
	return v


func buy(k: String, count := 1) -> String:
	var d: Dictionary = Items.DEF[k]
	var price: int = d.price * (int(d.st) if d.t == "ammo" else 1) * count
	if money < price:
		return "資金不足"
	var it := Items.make(k)
	if d.t == "ammo":
		it.n = int(d.st) * count
	if not Items.auto_place(stash, it):
		return "倉庫空間不足"
	money -= price
	save()
	return ""


func upgrade_safe() -> String:
	if safe_level + 1 >= SAFE_SIZES.size():
		return "安全箱已是最大"
	var nxt: Array = SAFE_SIZES[safe_level + 1]
	if money < nxt[2]:
		return "資金不足"
	money -= nxt[2]
	safe_level += 1
	overflow(Items.regrid(safe, nxt[0], nxt[1]))
	save()
	return ""


## Fills the backpack with ammo for the equipped guns from the stash, buying
## standard rounds when the stash runs out. Returns a short report.
func auto_ammo() -> String:
	var moved := 0
	var bought := 0
	var cost := 0
	for it in guns():
		var cal: String = Items.DEF[it.k].cal
		var want: int = _mag_of(it) * 4
		var have := Items.ammo_count(pack, cal)
		var levels := Items.ammo_levels(stash, cal)
		levels.reverse()
		for lv in levels:
			if have >= want:
				break
			var n := Items.ammo_take(stash, cal, lv, want - have)
			var left := Items.ammo_add(pack, cal, lv, n)
			if left > 0:
				Items.ammo_add(stash, cal, lv, left)
			have += n - left
			moved += n - left
			if left > 0:
				break
		if have < want:
			var p: int = Items.DEF[Items.ammo_key(cal, 2)].price
			var n := mini(want - have, money / p)
			if n > 0:
				var left := Items.ammo_add(pack, cal, 2, n)
				money -= p * (n - left)
				cost += p * (n - left)
				bought += n - left
	save()
	if moved == 0 and bought == 0:
		return "子彈已足夠（或背包已滿）"
	return "補充 %d 發%s" % [moved + bought, "，花費 ¥%s" % Hud.money(cost) if cost > 0 else ""]


func _mag_of(gun: Dictionary) -> int:
	var id: String = Items.GUN_DEF.get(gun.k, "")
	for d in WeaponDefs.LIST:
		if d.id == id:
			return d.mag
	return 30


## When the player has lost everything and is broke, hand out a basic kit.
func needs_free_kit() -> bool:
	if not guns().is_empty():
		return false
	for it in stash.items:
		if Items.DEF[it.k].t == "gun":
			return false
	return money < Items.DEF.k47.price + 2000


func give_free_kit() -> void:
	eq.main = Items.make("k47")
	if eq.bag == null:
		eq.bag = Items.make("b1")
		_rebuild_pack()
	Items.ammo_add(pack, "762x39", 1, 90)
	Items.auto_place(pack, Items.make("band"))
	save()


# ---------------------------------------------------------------- raid results
func apply_raid(result: Dictionary) -> void:
	raids += 1
	kills += int(result.get("kills", 0))
	if result.get("win", false):
		extracts += 1
		# equipment, backpack and safe box come home as they are
	else:
		for s in SLOTS:
			eq[s] = null
		pack = Items.grid_new(2, 1)
	if not result.get("win", false):
		pack = Items.grid_new(bag_size().x, bag_size().y)
	for g in [pack, safe]:
		for it in g.items:
			it.erase("hidden")
	last_raid = result
	save()
