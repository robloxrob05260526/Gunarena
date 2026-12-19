class_name Items
## Item database and grid inventory, ported from the Gray-arena economy:
## calibre ammo in six penetration levels, six levels of helmet and body
## armour with durability, backpacks that set the raid grid size, medical
## items, and collectibles in seven rarities. Every item has a size in grid
## cells (w x h); containers, the backpack, the safe box and the stash are grids.
##
## An item instance is a Dictionary: {k, x, y, rot} plus
##   v    sale value (collectibles roll it when found)
##   dur  current durability (helmet, armour)
##   n    stack count (ammo)
##   lm   rounds loaded in the magazine, amT ammo level loaded (guns)

const RARITY_NAMES := ["普通", "優良", "精良", "史詩", "傳說", "至臻", "神話"]
const RARITY_COLORS := [
	Color(0.72, 0.74, 0.7), Color(0.36, 0.72, 0.38), Color(0.3, 0.56, 0.95),
	Color(0.66, 0.4, 0.95), Color(0.98, 0.7, 0.2), Color(0.93, 0.27, 0.22), Color(1.0, 0.45, 0.75),
]

## calibre -> name, short name, base price per round, stack size
const CAL := {
	"556": ["5.56×45mm", "5.56", 13, 60],
	"762x39": ["7.62×39mm", "7.62", 13, 60],
	"762x51": ["7.62×51mm", "7.62N", 22, 40],
}
const AMMO_NAMES := ["普通彈", "標準彈", "穿甲彈", "高級穿甲彈", "特種穿甲彈", "鎢芯穿甲彈"]
const AMMO_DESC := [
	"最便宜、穿透力最差，打 2 級以上防具大多被擋下", "一般制式彈，能對付 1–2 級防具",
	"穿甲彈，能打穿 3 級以下防具", "高級穿甲彈，對 4 級防具也有效",
	"特種穿甲彈，能打穿 5 級防具", "鎢芯彈，6 級防具也擋不住；交易行買不到，只能在戰場上找到",
]
const AMMO_DMG := [1.0, 1.05, 1.1, 1.15, 1.2, 1.25]      # damage bonus per level
const AMMO_WEAR := [0.7, 0.85, 1.0, 1.2, 1.4, 1.65]       # armour wear per level
const AMMO_PRICE := [1.0, 1.8, 3.6, 7.5, 15.0, 32.0]

## item key -> WeaponDefs id
const GUN_DEF := {"ar": "m4", "k47": "ak", "s98": "sniper"}

const CONTAINERS := {
	"tool": {"name": "工具箱", "w": 5, "h": 3, "n": [2, 4], "time": 0.55,
		"pool": ["screw", "tape", "wire", "battery", "fuel", "board", "ammo", "band", "lighter", "cpu", "gpu", "energy", "arep", "pliers", "mmeter", "bulb"]},
	"weapon": {"name": "武器箱", "w": 6, "h": 3, "n": [2, 3], "time": 0.7,
		"pool": ["ammo", "ammo", "ammo", "gear", "gear", "gren", "gren", "k47", "ar", "s98", "nvg", "binoc"]},
	"med": {"name": "醫療物資", "w": 4, "h": 3, "n": [2, 4], "time": 0.5,
		"pool": ["band", "band", "med", "stim", "ifak", "ifak", "surg", "pain", "pain", "morph", "energy", "antib", "heart"]},
	"pc": {"name": "電腦主機", "w": 3, "h": 3, "n": [1, 3], "time": 0.8,
		"pool": ["battery", "board", "hdd", "chip", "tablet", "wire", "usb", "cpu", "gpu", "docs", "phone"]},
	"safe": {"name": "保險箱", "w": 4, "h": 2, "n": [2, 4], "time": 1.0, "min_r": 2,
		"pool": ["crown", "fegg", "gmaya", "buddha", "opaint", "gold", "chip", "tablet", "core", "phase", "sample", "diamond", "jade", "watch", "docs", "medal", "statue", "heart", "vase", "moonr", "pwatch", "dagger"]},
	"drawer": {"name": "抽屜櫃", "w": 4, "h": 2, "n": [1, 3], "time": 0.5,
		"pool": ["screw", "tape", "battery", "hdd", "band", "chip", "sample", "lighter", "cig", "tea", "cigar", "phone", "watch", "bottle", "camera", "pain", "energy", "usb", "medal", "ccase", "compass"]},
	"body": {"name": "敵人遺體", "w": 5, "h": 4, "n": [1, 2], "time": 0.6,
		"pool": ["band", "ifak", "cig", "lighter", "phone", "dwatch", "radio", "usb", "medal", "cans", "energy", "pain", "gren"]},
}
## chance weight of each rarity when a container rolls an item
const RARITY_WEIGHTS := [46.0, 30.0, 15.0, 6.5, 2.0, 0.45, 0.05]

static var DEF := _build()
static var _icons := {}


static func _build() -> Dictionary:
	var d := {
		"ar": {"n": "HK416 突擊步槍", "t": "gun", "slot": "main", "r": 2, "w": 4, "h": 2, "price": 9500, "cal": "556",
			"d": "5.56 口徑，射速快、後座穩，全距離都好用"},
		"k47": {"n": "AKM 突擊步槍", "t": "gun", "slot": "main", "r": 1, "w": 4, "h": 2, "price": 7200, "cal": "762x39",
			"d": "7.62 口徑，單發傷害高，後座較大"},
		"s98": {"n": "M24 栓動狙擊槍", "t": "gun", "slot": "main", "r": 4, "w": 5, "h": 2, "price": 32000, "cal": "762x51",
			"d": "7.62N 口徑，一槍爆頭，附 8 倍狙擊鏡"},
		"b1": {"n": "小型背包", "t": "bag", "slot": "bag", "r": 0, "w": 2, "h": 2, "price": 1200, "cw": 3, "ch": 2, "d": "背包空間 3×2"},
		"b2": {"n": "戰術背包", "t": "bag", "slot": "bag", "r": 1, "w": 2, "h": 2, "price": 4500, "cw": 4, "ch": 3, "d": "背包空間 4×3"},
		"b3": {"n": "大型登山包", "t": "bag", "slot": "bag", "r": 2, "w": 3, "h": 3, "price": 11000, "cw": 5, "ch": 4, "d": "背包空間 5×4"},
		"band": {"n": "繃帶", "t": "med", "r": 0, "w": 1, "h": 1, "price": 300, "heal": 25, "ut": 1.2, "d": "回復 25 生命"},
		"ifak": {"n": "IFAK 急救包", "t": "med", "r": 1, "w": 1, "h": 1, "price": 1100, "heal": 45, "ut": 1.7, "d": "快速回復 45 生命"},
		"med": {"n": "醫療包", "t": "med", "r": 1, "w": 1, "h": 2, "price": 1500, "heal": 70, "ut": 2.5, "d": "回復 70 生命"},
		"surg": {"n": "野戰手術包", "t": "med", "r": 3, "w": 2, "h": 2, "price": 6800, "heal": 100, "ut": 5.0, "d": "回滿生命，但需 5 秒"},
		"pain": {"n": "止痛藥", "t": "med", "r": 1, "w": 1, "h": 1, "price": 900, "heal": 0, "ut": 0.9, "regen": 25.0, "d": "25 秒內每秒回復 2 生命"},
		"morph": {"n": "嗎啡注射劑", "t": "med", "r": 2, "w": 1, "h": 1, "price": 3200, "heal": 10, "ut": 0.9, "dr": 20.0, "d": "20 秒內受到傷害 -25%"},
		"energy": {"n": "能量飲料", "t": "med", "r": 0, "w": 1, "h": 2, "price": 500, "heal": 5, "ut": 1.2, "spd": 30.0, "d": "30 秒內移動速度 +8%"},
		"stim": {"n": "腎上腺素", "t": "med", "r": 2, "w": 1, "h": 1, "price": 2600, "heal": 15, "ut": 0.8, "stam": 30.0, "d": "回復 15 生命，30 秒內體力不減"},
		"arep": {"n": "護甲維修包", "t": "med", "r": 2, "w": 2, "h": 1, "price": 4200, "heal": 0, "ut": 3.5, "rep": 0.5, "d": "頭盔與護甲耐久回復 50%"},
		"gren": {"n": "破片手榴彈", "t": "gren", "r": 1, "w": 1, "h": 1, "price": 1200, "d": "投擲後 3 秒爆炸"},
	}
	var loot := [
		["screw", "螺絲", 0, 1, 1, 120, 300], ["tape", "膠帶", 0, 1, 1, 150, 400], ["wire", "電線", 0, 1, 2, 250, 600],
		["battery", "電池", 1, 1, 1, 600, 1300], ["fuel", "燃料罐", 1, 1, 2, 1000, 2200],
		["board", "電路板", 2, 2, 1, 2500, 5000], ["hdd", "軍用硬碟", 2, 1, 1, 4000, 8000], ["chip", "加密晶片", 3, 1, 1, 9000, 16000],
		["sample", "實驗樣本", 3, 1, 2, 14000, 26000], ["tablet", "軍用平板", 3, 2, 1, 16000, 28000],
		["lighter", "打火機", 0, 1, 1, 150, 450], ["cig", "香菸", 0, 1, 1, 200, 500], ["tea", "茶葉罐", 1, 1, 1, 800, 1600],
		["cigar", "古巴雪茄", 1, 1, 1, 900, 1900], ["phone", "智慧手機", 1, 1, 1, 1500, 3000], ["antib", "抗生素", 1, 1, 1, 1200, 2600],
		["watch", "機械錶", 2, 1, 1, 3500, 7000], ["usb", "加密隨身碟", 2, 1, 1, 4000, 7500], ["medal", "軍功章", 2, 1, 1, 3800, 6500],
		["bottle", "陳年威士忌", 2, 1, 2, 4500, 8500], ["cpu", "伺服器處理器", 2, 1, 1, 5000, 9000], ["camera", "單眼相機", 2, 2, 1, 6000, 11000],
		["gpu", "顯示卡", 3, 2, 1, 12000, 20000], ["docs", "機密文件", 3, 1, 1, 10000, 18000], ["satphone", "衛星電話", 3, 1, 2, 13000, 22000],
		["nvg", "夜視鏡", 3, 2, 1, 15000, 25000], ["drone", "軍用無人機", 3, 2, 2, 18000, 30000],
		["thermal", "熱成像儀", 4, 2, 1, 30000, 48000], ["diamond", "鑽石原石", 4, 1, 1, 32000, 50000], ["jade", "翡翠擺件", 4, 1, 1, 35000, 55000],
		["vase", "古董花瓶", 4, 2, 2, 50000, 80000], ["statue", "黃金雕像", 5, 2, 2, 180000, 280000], ["heart", "人工心臟", 5, 1, 1, 200000, 320000],
		["pliers", "老虎鉗", 0, 1, 1, 180, 420], ["bulb", "舊燈泡", 0, 1, 1, 120, 300], ["cans", "軍用罐頭", 0, 1, 1, 250, 520],
		["gmask", "防毒面具", 1, 2, 1, 1200, 2400], ["dwatch", "電子錶", 1, 1, 1, 900, 1800], ["mmeter", "三用電表", 1, 1, 1, 1100, 2100],
		["goblet", "黃銅酒杯", 1, 1, 1, 1300, 2600], ["binoc", "軍用望遠鏡", 2, 2, 1, 4200, 7600], ["radio", "軍用無線電", 2, 1, 2, 4800, 8200],
		["compass", "航海羅盤", 2, 1, 1, 3600, 6800], ["ccase", "銀製菸盒", 2, 1, 1, 3900, 7000],
		["laptop", "加固筆電", 3, 2, 2, 12000, 21000], ["pwatch", "古董懷錶", 3, 1, 1, 11000, 19000], ["vcam", "老式攝影機", 3, 2, 2, 10500, 18500],
		["dagger", "鑲金匕首", 4, 2, 1, 28000, 44000], ["bronze", "青銅鯨雕", 4, 2, 1, 30000, 47000], ["bust", "大理石胸像", 4, 2, 2, 42000, 65000],
		["moonr", "月岩樣本", 5, 1, 1, 160000, 250000], ["spinst", "太空儀表", 5, 2, 2, 190000, 300000],
		["gold", "金條", 4, 1, 1, 26000, 36000], ["core", "原型核心", 4, 2, 2, 45000, 70000], ["phase", "相位核心", 5, 1, 1, 150000, 230000],
		["crown", "皇室王冠", 6, 2, 2, 620000, 900000], ["fegg", "珠寶彩蛋", 6, 1, 2, 520000, 780000], ["gmaya", "黃金神面", 6, 2, 2, 560000, 840000],
		["buddha", "鎏金佛像", 6, 2, 2, 540000, 820000], ["opaint", "古典油畫", 6, 2, 2, 480000, 720000],
	]
	for l in loot:
		d[l[0]] = {"n": l[1], "t": "loot", "r": l[2], "w": l[3], "h": l[4], "min": l[5], "max": l[6], "price": (l[5] + l[6]) / 2,
			"d": "收藏品，可在交易行出售換資金"}
	for c in CAL:
		var cd: Array = CAL[c]
		for lv in range(1, 7):
			d[ammo_key(c, lv)] = {"n": "%s %s" % [cd[0], AMMO_NAMES[lv - 1]], "sn": "%s %s" % [cd[1], AMMO_NAMES[lv - 1].substr(0, 2)],
				"t": "ammo", "cal": c, "lv": lv, "r": lv - 1, "w": 1, "h": 1, "st": cd[3], "img": "am_" + c,
				"price": maxi(1, roundi(cd[2] * AMMO_PRICE[lv - 1])), "d": AMMO_DESC[lv - 1]}
	var gear := {
		"helmet": [["h1", "1 級 軟式頭盔", 25, 1200], ["h2", "2 級 戰術頭盔", 35, 2800], ["h3", "3 級 防彈頭盔", 45, 6500],
			["h4", "4 級 通訊頭盔", 55, 14000], ["h5", "5 級 重型防彈頭盔", 65, 30000], ["h6", "6 級 全罩式頭盔", 75, 68000]],
		"armor": [["a1", "1 級 防刺背心", 40, 1500], ["a2", "2 級 軟式防彈衣", 60, 3800], ["a3", "3 級 防彈背心", 80, 8500],
			["a4", "4 級 戰術護甲", 100, 18000], ["a5", "5 級 重型插板護甲", 120, 38000], ["a6", "6 級 全身防護甲", 140, 80000]],
	}
	for t in gear:
		var i := 0
		for g in gear[t]:
			d[g[0]] = {"n": g[1], "t": t, "slot": t, "r": i, "w": 2, "h": 2, "price": g[3], "dur": g[2], "lv": i + 1,
				"mv": (0.97 if i == 4 else 0.94) if i >= 4 and t == "armor" else 1.0,
				"d": ("保護頭部" if t == "helmet" else "保護胸腹") + "，耐久 %d；子彈等級越高越容易打穿" % g[2]}
			i += 1
	return d


static func ammo_key(cal: String, lv: int) -> String:
	return "am_%s_%d" % [cal, lv]


static func def(k: String) -> Dictionary:
	return DEF.get(k, {})


static func make(k: String) -> Dictionary:
	if k == "ammo":
		return random_ammo()
	if k == "gear":
		return make(("h" if randf() < 0.5 else "a") + str(1 + _pick_weighted([40.0, 32.0, 18.0, 7.0, 2.5, 0.5])))
	var d: Dictionary = DEF[k]
	var it := {"k": k, "x": 0, "y": 0, "rot": false}
	if d.t == "loot":
		it.v = roundi(randf_range(d.min, d.max) / 10.0) * 10
	if d.has("dur"):
		it.dur = float(d.dur)
	if d.t == "ammo":
		it.n = d.st
	return it


static func make_ammo(cal: String, lv: int, n: int) -> Dictionary:
	var it := make(ammo_key(cal, lv))
	it.n = maxi(1, n)
	return it


static func random_ammo(lv := 0, cal := "") -> Dictionary:
	if cal == "":
		cal = CAL.keys().pick_random()
	if lv <= 0:
		lv = 1 + _pick_weighted([34.0, 30.0, 19.0, 10.0, 5.0, 2.0])
	var st: int = CAL[cal][3]
	return make_ammo(cal, lv, roundi(st * randf_range(0.15 if lv >= 5 else 0.25, 0.4 if lv >= 5 else 0.65)))


static func _pick_weighted(w: Array) -> int:
	var total := 0.0
	for x in w:
		total += x
	var r := randf() * total
	for i in w.size():
		r -= w[i]
		if r < 0.0:
			return i
	return 0


# ---------------------------------------------------------------- values
static func value(it: Dictionary) -> int:
	var d: Dictionary = DEF[it.k]
	match d.t:
		"loot":
			return int(it.get("v", d.price))
		"ammo":
			return d.price * int(it.get("n", 1))
	if d.has("dur"):
		return roundi(d.price * (0.35 + 0.65 * float(it.get("dur", d.dur)) / d.dur))
	return d.price


## Collectibles sell for their full value, everything else at 70%.
static func sell_value(it: Dictionary) -> int:
	return value(it) if DEF[it.k].t == "loot" else roundi(value(it) * 0.7)


static func rarity(it: Dictionary) -> int:
	return DEF[it.k].r


static func color(it: Dictionary) -> Color:
	return RARITY_COLORS[clampi(rarity(it), 0, RARITY_COLORS.size() - 1)]


static func item_name(it: Dictionary) -> String:
	return DEF[it.k].n


static func icon(k: String) -> Texture2D:
	var d: Dictionary = DEF.get(k, {})
	var file: String = d.get("img", k)
	if file == "watch":
		file = "dwatch"
	if _icons.has(file):
		return _icons[file]
	var path := "res://assets/ui/items/%s.webp" % file
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_icons[file] = tex
	return tex


# ---------------------------------------------------------------- grids
static func grid_new(w: int, h: int) -> Dictionary:
	return {"w": w, "h": h, "items": []}


static func iw(it: Dictionary) -> int:
	return DEF[it.k].h if it.rot else DEF[it.k].w


static func ih(it: Dictionary) -> int:
	return DEF[it.k].w if it.rot else DEF[it.k].h


static func fits(g: Dictionary, x: int, y: int, w: int, h: int, ignore = null) -> bool:
	if x < 0 or y < 0 or x + w > g.w or y + h > g.h:
		return false
	for it in g.items:
		if it == ignore:
			continue
		if x < it.x + iw(it) and x + w > it.x and y < it.y + ih(it) and y + h > it.y:
			return false
	return true


static func auto_place(g: Dictionary, it: Dictionary) -> bool:
	var d: Dictionary = DEF[it.k]
	if d.t == "ammo" and stack_into(g, it):
		return true
	for rot in [false, true]:
		if rot and d.w == d.h:
			continue
		var w: int = d.h if rot else d.w
		var h: int = d.w if rot else d.h
		for y in range(0, g.h - h + 1):
			for x in range(0, g.w - w + 1):
				if fits(g, x, y, w, h):
					it.x = x
					it.y = y
					it.rot = rot
					g.items.append(it)
					return true
	return false


## Tops up partial stacks of the same ammo; true when nothing is left over.
static func stack_into(g: Dictionary, it: Dictionary) -> bool:
	var st: int = DEF[it.k].st
	for o in g.items:
		if o.k == it.k and int(o.n) < st:
			var t := mini(st - int(o.n), int(it.n))
			o.n = int(o.n) + t
			it.n = int(it.n) - t
			if it.n <= 0:
				return true
	return false


static func grid_remove(g: Dictionary, it: Dictionary) -> void:
	g.items.erase(it)


static func grid_value(g: Dictionary) -> int:
	var v := 0
	for it in g.items:
		v += value(it)
	return v


static func grid_cells(g: Dictionary) -> int:
	var n := 0
	for it in g.items:
		n += DEF[it.k].w * DEF[it.k].h
	return n


## Moves every item into a new grid of another size; returns what did not fit.
static func regrid(g: Dictionary, w: int, h: int) -> Array:
	var old: Array = g.items
	g.w = w
	g.h = h
	g.items = []
	var left := []
	old.sort_custom(func(a, b): return DEF[a.k].w * DEF[a.k].h > DEF[b.k].w * DEF[b.k].h)
	for it in old:
		if not auto_place(g, it):
			left.append(it)
	return left


static func count_kind(g: Dictionary, t: String) -> int:
	var n := 0
	for it in g.items:
		if DEF[it.k].t == t:
			n += 1
	return n


# ---------------------------------------------------------------- ammo
static func ammo_count(g: Dictionary, cal: String, lv := 0) -> int:
	var n := 0
	for it in g.items:
		var d: Dictionary = DEF[it.k]
		if d.t == "ammo" and d.cal == cal and (lv == 0 or d.lv == lv):
			n += int(it.n)
	return n


static func ammo_take(g: Dictionary, cal: String, lv: int, n: int) -> int:
	var got := 0
	var stacks: Array = g.items.filter(func(it): return DEF[it.k].t == "ammo" and DEF[it.k].cal == cal and DEF[it.k].lv == lv)
	stacks.sort_custom(func(a, b): return int(a.n) < int(b.n))
	for it in stacks:
		if got >= n:
			break
		var t := mini(int(it.n), n - got)
		it.n = int(it.n) - t
		got += t
		if it.n <= 0:
			g.items.erase(it)
	return got


## Returns how many rounds did not fit.
static func ammo_add(g: Dictionary, cal: String, lv: int, n: int) -> int:
	var st: int = CAL[cal][3]
	while n > 0:
		var it := make_ammo(cal, lv, mini(st, n))
		var put := int(it.n)
		if not auto_place(g, it):
			return n - (put - int(it.n))
		n -= put
	return 0


static func ammo_levels(g: Dictionary, cal: String) -> Array:
	var out := []
	for lv in range(1, 7):
		if ammo_count(g, cal, lv) > 0:
			out.append(lv)
	return out


# ---------------------------------------------------------------- armour
## Share of the damage armour stops, from bullet level minus armour level.
static func pen_block(am: int, lv: int) -> float:
	var d := am - lv
	if d >= 2:
		return 0.08
	if d == 1:
		return 0.22
	if d == 0:
		return 0.45
	if d == -1:
		return 0.68
	return 0.85


## [damage that gets through, durability lost]. Worn armour blocks less.
static func armor_hit(dmg: float, am: int, lv: int, dur: float, max_dur: float) -> Array:
	if lv <= 0 or dur <= 0.0:
		return [dmg, 0.0]
	am = clampi(am, 1, 6)
	var b := pen_block(am, lv) * (0.55 + 0.45 * minf(1.0, dur / (max_dur * 0.5)))
	return [dmg * (1.0 - b), dmg * AMMO_WEAR[am - 1] * (1.0 if am >= lv else 0.75)]


# ---------------------------------------------------------------- loot
static func roll_container(kind: String, player_cals: Array = []) -> Dictionary:
	var c: Dictionary = CONTAINERS[kind]
	var g := grid_new(c.w, c.h)
	var n := randi_range(c.n[0], c.n[1])
	var min_r: int = c.get("min_r", 0)
	for i in n:
		var it := roll_from_pool(c.pool, min_r, player_cals)
		if not it.is_empty():
			it.hidden = true
			auto_place(g, it)
	return g


static func roll_from_pool(pool: Array, min_r := 0, player_cals: Array = []) -> Dictionary:
	var want := min_r + _pick_weighted(RARITY_WEIGHTS.slice(min_r))
	# closest rarity present in the pool
	for spread in 7:
		var cands := pool.filter(func(k):
			if k == "ammo" or k == "gear":
				return spread >= 1
			return absi(DEF[k].r - want) == spread)
		if cands.size() > 0:
			var k: String = cands.pick_random()
			if k == "ammo":
				var cal: String = player_cals.pick_random() if player_cals.size() > 0 and randf() < 0.5 else ""
				return random_ammo(0, cal)
			return make(k)
	return {}


static func search_time(it: Dictionary) -> float:
	return 0.35 + 0.22 * rarity(it)
