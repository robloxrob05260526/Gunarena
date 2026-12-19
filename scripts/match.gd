extends Node3D
class_name Match
## One raid: go in with the gear from the lobby, search containers and fallen
## soldiers, then reach an extraction point and stay inside it until the
## countdown ends. Dying, quitting or running out of time loses everything
## worn and carried; only the safe box comes home.

signal finished(result: Dictionary)

const RAID_TIME := 20.0 * 60.0
const EXTRACT_TIME := 8.0
const EXTRACT_RADIUS := 5.0

var level: Level
var player: Player
var hud: Hud
var touch: TouchControls
var fx: Fx
var inv: RaidInventory

var phase := "loading"   # loading, raid, done
var time_left := RAID_TIME
var extract_left := EXTRACT_TIME
var extracting_at := -1
var kills := 0
var headshots := 0
var elapsed := 0.0
var start_value := 0
var paid := {}            # extraction index -> true once paid
var _alerted_extract := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	level = Level.new()
	add_child(level)
	level.build()
	fx = Fx.new()
	add_child(fx)
	hud = Hud.new()
	add_child(hud)
	hud.show_loading(true)
	level.ready_to_play.connect(_start)


func _start() -> void:
	if Profile.guns().is_empty():
		Profile.give_free_kit()
	start_value = Profile.loadout_value()
	player = Player.new()
	player.add_to_group("player")
	player.pack = Profile.pack
	player.safe = Profile.safe
	player.helmet = Profile.eq.helmet
	player.armor = Profile.eq.armor
	player.guns = Profile.guns()
	add_child(player)  # weapons are created in _ready, so set them right after
	player.global_transform = level.player_spawn
	player.died.connect(_on_player_died)
	player.container_opened.connect(_open_container)
	if Game.is_touch:
		touch = TouchControls.new()
		touch.player = player
		touch.match_ref = self
		add_child(touch)
	inv = RaidInventory.new()
	inv.m = self
	add_child(inv)
	hud.bind(self)
	hud.show_loading(false)
	var extra: int = Game.difficulty_value([-1, 0, 1])
	for post in level.enemy_posts:
		for i in maxi(1, post.count + (extra if post.count > 2 else 0)):
			var r := Vector2.from_angle(randf() * TAU) * randf_range(0.5, post.radius)
			_spawn_enemy(post.pos + Vector3(r.x, 0.1, r.y), post.pos, post.radius)
	for spot in level.loot_spots:
		var l := Lootable.new()
		l.kind = spot[1]
		add_child(l)
		l.global_position = spot[0]
	phase = "raid"
	Sfx.loop("ambience", true, -12.0)
	Sfx.loop("waves", true, -14.0)
	hud.banner("港區突襲", "攜帶裝備 ¥%s　活著撤離才算數" % Hud.money(start_value))
	hud.set_objective("搜刮物資，前往撤離點")


func _spawn_enemy(pos: Vector3, post: Vector3, radius: float) -> Enemy:
	var e := Enemy.new()
	e.setup(post, radius, player)
	add_child(e)
	e.global_position = pos
	e.killed.connect(_on_enemy_killed)
	return e


func _on_enemy_killed(e: Enemy, head: bool) -> void:
	kills += 1
	if head:
		headshots += 1
	var tag := ""
	if e.armor_lv > 0:
		tag = "　%d 級甲" % e.armor_lv
	hud.kill_feed("擊殺敵人" + ("　爆頭" if head else "") + tag, Hud.RED if head else Hud.INK)
	var body := Lootable.new()
	body.kind = "body"
	body.extra = e.drops()
	add_child(body)
	body.global_position = e.global_position


func on_item_taken(it: Dictionary) -> void:
	var r := Items.rarity(it)
	hud.kill_feed("+ %s　¥%s" % [Items.item_name(it), Hud.money(Items.value(it))], Items.color(it))


# ---------------------------------------------------------------- inventory
func _open_container(c: Lootable) -> void:
	_set_ui(true)
	inv.open(c)


func open_inventory() -> void:
	if player.dead or phase != "raid":
		return
	player.searching = null
	_set_ui(true)
	inv.open(null)


func close_inventory() -> void:
	inv.close()
	player.close_search()
	_set_ui(false)


func _set_ui(on: bool) -> void:
	player.ui_open = on
	player.touch_fire = false
	player.touch_move = Vector2.ZERO
	if touch:
		touch.visible = not on
		touch.release_all()
	if not Game.is_touch:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func inventory_open() -> bool:
	return inv != null and inv.visible


## Swaps in a helmet, armour, backpack or gun found in the raid.
func equip_in_raid(it: Dictionary, from: Dictionary) -> String:
	var d: Dictionary = Items.DEF[it.k]
	Items.grid_remove(from, it)
	match d.t:
		"helmet", "armor":
			var prev = player.helmet if d.t == "helmet" else player.armor
			if d.t == "helmet":
				player.helmet = it
			else:
				player.armor = it
			Profile.eq[d.t] = it
			if prev != null and not Items.auto_place(from, prev) and not Items.auto_place(player.pack, prev):
				drop_items([prev])
		"bag":
			var prev = Profile.eq.bag
			Profile.eq.bag = it
			var s := Profile.bag_size()
			var left := Items.regrid(player.pack, s.x, s.y)
			if prev != null:
				left.append(prev)
			for x in left:
				if not Items.auto_place(from, x):
					drop_items([x])
		"gun":
			if player.weapons.guns.size() >= 2:
				Items.auto_place(from, it)
				return "槍位已滿"
			player.weapons.add_gun(it)
			Profile.eq[("main" if Profile.eq.main == null else "main2")] = it
	return ""


func unequip_in_raid(slot: String) -> String:
	var it = Profile.eq.get(slot) if slot in ["helmet", "armor"] else null
	if slot in ["main", "main2"]:
		var idx := 0 if slot == "main" else 1
		if idx >= player.weapons.guns.size() or player.weapons.guns.size() < 2:
			return "至少要留一把槍"
		it = player.weapons.guns[idx]
	if it == null:
		return ""
	if not Items.auto_place(player.pack, it):
		return "背包已滿"
	match slot:
		"helmet":
			player.helmet = null
			Profile.eq.helmet = null
		"armor":
			player.armor = null
			Profile.eq.armor = null
		_:
			player.weapons.remove_gun(it)
			_sync_gun_slots()
	return ""


func _sync_gun_slots() -> void:
	var g: Array = player.weapons.guns
	Profile.eq.main = g[0] if g.size() > 0 else null
	Profile.eq.main2 = g[1] if g.size() > 1 else null


## Drops items on the ground as a small pile the player can search again.
func drop_items(items: Array) -> void:
	var pile := Lootable.new()
	pile.kind = "body"
	add_child(pile)
	pile.global_position = player.global_position - player.global_basis.z * 0.8
	pile.grid.items.clear()
	for it in items:
		it.erase("hidden")
		while not Items.auto_place(pile.grid, it):
			pile.grid.h += 1
	pile.opened = true
	pile.on_changed()


## Waypoints shown on the compass and screen: [position, label].
func objective_points() -> Array:
	var out := []
	for i in level.extract_points.size():
		var x: Dictionary = level.extract_points[i]
		out.append([x.pos, x.name + _extract_note(i)])
	return out


func _extract_note(i: int) -> String:
	var x: Dictionary = level.extract_points[i]
	if x.has("open_at") and elapsed < x.open_at:
		var t := int(x.open_at - elapsed)
		return "（%d:%02d 後開放）" % [t / 60, t % 60]
	if x.has("cost") and not paid.has(i):
		return "（付費 ¥%s）" % Hud.money(x.cost)
	return ""


func _process(delta: float) -> void:
	if phase != "raid":
		return
	elapsed += delta
	time_left -= delta
	if Input.is_action_just_pressed("pause") and not inventory_open():
		set_paused(true)
	if Input.is_action_just_pressed("inventory") and not inventory_open():
		open_inventory()
	if time_left <= 0.0:
		hud.banner("行動超時", "未能撤離，裝備全部遺失")
		_finish(false)
		return
	var at := -1
	for i in level.extract_points.size():
		if player.global_position.distance_to(level.extract_points[i].pos) < EXTRACT_RADIUS:
			at = i
	if at != extracting_at:
		extracting_at = at
		extract_left = EXTRACT_TIME
		if at >= 0:
			var x: Dictionary = level.extract_points[at]
			if x.has("open_at") and elapsed < x.open_at:
				hud.banner("撤離點未開放", _extract_note(at))
			elif x.has("cost") and not paid.has(at):
				if Profile.money >= x.cost:
					Profile.money -= int(x.cost)
					paid[at] = true
					hud.banner("已支付撤離費", "¥%s，留在撤離區內" % Hud.money(x.cost))
				else:
					hud.banner("資金不足", "需要 ¥%s" % Hud.money(x.cost))
			else:
				hud.banner("開始撤離", "留在撤離區內")
			if not _alerted_extract:
				_alerted_extract = true
				Game.make_noise(player.global_position, 60.0)
	var usable := at >= 0 and _extract_note(at) == ""
	if usable and not player.dead:
		extract_left -= delta
		hud.set_extract(1.0 - extract_left / EXTRACT_TIME, extract_left)
		if extract_left <= 0.0:
			_finish(true)
	else:
		hud.set_extract(-1.0, 0.0)


func _on_player_died() -> void:
	close_inventory()
	hud.banner("行動失敗", "你陣亡了，只有安全箱裡的物品保留")
	get_tree().create_timer(3.0).timeout.connect(func(): _finish(false))


func _finish(win: bool) -> void:
	if phase == "done":
		return
	phase = "done"
	if inv:
		inv.close()
	Sfx.stop_all_loops()
	var carried := Profile.loadout_value()
	var safe_v := Items.grid_value(Profile.safe)
	var brought := carried + safe_v if win else safe_v
	if win:
		hud.banner("撤離成功", "帶出 ¥" + Hud.money(brought))
		Sfx.play("objective")
	var items := []
	for g in ([Profile.pack, Profile.safe] if win else [Profile.safe]):
		for it in g.items:
			if not it.get("hidden", false):
				items.append({"k": it.k, "v": Items.value(it)})
	var result := {
		"win": win, "kills": kills, "headshots": headshots, "time": elapsed,
		"accuracy": player.weapons.accuracy(), "extracted_value": brought,
		"start_value": start_value, "lost_value": 0 if win else carried,
		"profit": brought - start_value if win else safe_v - start_value,
		"items": items,
	}
	result.score = maxi(0, brought / 100 + kills * 100 + headshots * 50 + (1000 if win else 0))
	Profile.apply_raid(result)
	get_tree().create_timer(2.5 if win else 0.1).timeout.connect(func(): finished.emit(result))


func set_paused(on: bool) -> void:
	if phase == "done":
		return
	get_tree().paused = on
	hud.show_pause(on)
	if not Game.is_touch:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED


func quit_to_menu() -> void:
	get_tree().paused = false
	_finish(false)
