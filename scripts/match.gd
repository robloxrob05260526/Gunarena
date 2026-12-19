extends Node3D
class_name Match
## One raid: search containers and fallen soldiers for valuables, then reach
## an extraction point and stay inside it until the countdown ends. Dying or
## running out of time loses everything in the backpack.

signal finished(result: Dictionary)

const RAID_TIME := 15.0 * 60.0
const EXTRACT_TIME := 8.0
const EXTRACT_RADIUS := 5.0

var level: Level
var player: Player
var hud: Hud
var touch: TouchControls
var fx: Fx

var phase := "loading"   # loading, raid, done
var time_left := RAID_TIME
var extract_left := EXTRACT_TIME
var extracting_at := -1
var kills := 0
var headshots := 0
var elapsed := 0.0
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
	player = Player.new()
	player.add_to_group("player")
	add_child(player)
	player.global_transform = level.player_spawn
	player.died.connect(_on_player_died)
	player.loot_taken.connect(_on_loot)
	if Game.is_touch:
		touch = TouchControls.new()
		touch.player = player
		touch.match_ref = self
		add_child(touch)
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
	for p in [Vector3(-20, 0, 30), Vector3(18, 0, 26), Vector3(-26, 0, 6), Vector3(26, 0, -10), Vector3(-6, 0, -28)]:
		_drop("ammo" if randf() < 0.6 else "med", p)
	phase = "raid"
	Sfx.loop("ambience", true, -12.0)
	Sfx.loop("waves", true, -14.0)
	hud.banner("港區突襲", "搜刮物資，活著撤離才算數")
	hud.set_objective("搜刮物資，前往撤離點")


func _spawn_enemy(pos: Vector3, post: Vector3, radius: float) -> Enemy:
	var e := Enemy.new()
	e.setup(post, radius, player)
	add_child(e)
	e.global_position = pos
	e.killed.connect(_on_enemy_killed)
	return e


func _drop(kind: String, pos: Vector3) -> void:
	var pk := Pickup.new()
	pk.kind = kind
	add_child(pk)
	pk.global_position = pos


func _on_enemy_killed(e: Enemy, head: bool) -> void:
	kills += 1
	if head:
		headshots += 1
	hud.kill_feed("擊殺敵人" + ("　爆頭" if head else ""), Hud.RED if head else Hud.INK)
	var body := Lootable.new()
	body.kind = "body"
	add_child(body)
	body.global_position = e.global_position
	var roll := randf()
	if roll < 0.35:
		_drop("ammo", e.global_position + Vector3(0.7, 0.05, 0.3))
	elif roll < 0.5:
		_drop("med", e.global_position + Vector3(0.7, 0.05, 0.3))
	elif roll < 0.58:
		_drop("grenade", e.global_position + Vector3(0.7, 0.05, 0.3))


func _on_loot(items: Array) -> void:
	if items.is_empty():
		if player.backpack.size() >= Player.BACKPACK_SLOTS:
			hud.kill_feed("背包已滿", Hud.RED)
		else:
			hud.kill_feed("什麼都沒有", Hud.DIM)
		return
	for it in items:
		hud.kill_feed("+ %s　¥%s" % [it.name, Hud.money(it.value)], Lootable.RARITY_COLORS[it.rarity])
	if items.any(func(it): return it.rarity >= 3):
		Sfx.play("objective", -2.0)


## Waypoints shown on the compass and screen: [position, label].
func objective_points() -> Array:
	var out := []
	for x in level.extract_points:
		out.append([x.pos, x.name])
	return out


func _process(delta: float) -> void:
	if phase != "raid":
		return
	elapsed += delta
	time_left -= delta
	if Input.is_action_just_pressed("pause"):
		set_paused(true)
	if time_left <= 0.0:
		hud.banner("行動超時", "未能撤離")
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
			hud.banner("開始撤離", "留在撤離區內")
			if not _alerted_extract:
				_alerted_extract = true
				Game.make_noise(player.global_position, 60.0)
	if at >= 0 and not player.dead:
		extract_left -= delta
		hud.set_extract(1.0 - extract_left / EXTRACT_TIME, extract_left)
		if extract_left <= 0.0:
			_finish(true)
	else:
		hud.set_extract(-1.0, 0.0)


func _on_player_died() -> void:
	hud.banner("行動失敗", "你陣亡了，背包物資全部遺失")
	get_tree().create_timer(3.0).timeout.connect(func(): _finish(false))


func _finish(win: bool) -> void:
	if phase == "done":
		return
	phase = "done"
	Sfx.stop_all_loops()
	var value := player.backpack_value() if win else 0
	if win:
		hud.banner("撤離成功", "帶出物資 ¥" + Hud.money(value))
		Sfx.play("objective")
	var score := value / 100 + kills * 100 + headshots * 50 + (1000 if win else 0)
	var result := {
		"win": win, "kills": kills, "headshots": headshots, "time": elapsed,
		"accuracy": player.weapons.accuracy(), "score": score, "extracted_value": value,
		"items": player.backpack.duplicate() if win else [],
	}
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
