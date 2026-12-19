extends Node3D
class_name Match
## One extraction run: collect the intel, reach the helipad, hold until the
## helicopter lands. Owns the level, player, enemies, HUD and touch controls.

signal finished(result: Dictionary)

const HOLD_TIME := 30.0
const EXTRACT_RADIUS := 6.0

var level: Level
var player: Player
var hud: Hud
var touch: TouchControls
var fx: Fx

var phase := "loading"   # loading, infil, exfil, hold, done
var intel_total := 0
var intel_got := 0
var hold_left := HOLD_TIME
var kills := 0
var headshots := 0
var elapsed := 0.0
var _waves := 0
var _heli_on := false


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
	for p in level.intel_points:
		var pk := Pickup.new()
		pk.kind = "intel"
		add_child(pk)
		pk.global_position = p
		pk.collected.connect(_on_intel)
		intel_total += 1
	for p in [Vector3(-20, 0, 30), Vector3(18, 0, 26), Vector3(-26, 0, 6), Vector3(26, 0, -10), Vector3(-6, 0, -28)]:
		_drop("ammo" if randf() < 0.6 else "med", p)
	phase = "infil"
	Sfx.loop("ambience", true, -12.0)
	Sfx.loop("waves", true, -14.0)
	hud.banner("港區撤離行動", "搜索 %d 份情報，然後前往直升機撤離點" % intel_total)
	_update_objective()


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
	hud.kill_feed("擊殺敵人" + ("（爆頭）" if head else ""), head)
	var roll := randf()
	if roll < 0.3:
		_drop("ammo", e.global_position + Vector3(0.5, 0.05, 0))
	elif roll < 0.45:
		_drop("med", e.global_position + Vector3(0.5, 0.05, 0))
	elif roll < 0.52:
		_drop("grenade", e.global_position + Vector3(0.5, 0.05, 0))


func _on_intel(_p: Pickup) -> void:
	intel_got += 1
	Sfx.play("objective", -2.0)
	Game.make_noise(player.global_position, 30.0)
	if intel_got >= intel_total:
		phase = "exfil"
		hud.banner("情報已全部取得", "前往直升機撤離點")
	else:
		hud.banner("取得情報 %d/%d" % [intel_got, intel_total], "")
	_update_objective()


func _update_objective() -> void:
	match phase:
		"infil":
			hud.set_objective("搜索情報 %d/%d" % [intel_got, intel_total])
		"exfil":
			hud.set_objective("前往撤離點")
		"hold":
			hud.set_objective("守住撤離點，等待直升機")


## Where the HUD waypoint points.
func objective_points() -> Array:
	if phase == "infil":
		var pts := []
		for c in get_children():
			if c is Pickup and c.kind == "intel":
				pts.append(c.global_position)
		return pts
	if phase == "exfil" or phase == "hold":
		return [level.extraction_point]
	return []


func _process(delta: float) -> void:
	if phase == "loading" or phase == "done":
		return
	elapsed += delta
	if Input.is_action_just_pressed("pause"):
		set_paused(true)
	var on_pad := player.global_position.distance_to(level.extraction_point) < EXTRACT_RADIUS
	if phase == "exfil" and on_pad:
		phase = "hold"
		hud.banner("撤離倒數開始", "守住撤離點 %d 秒" % int(HOLD_TIME))
		_reinforce(4)
		_update_objective()
	if phase == "hold":
		if on_pad:
			hold_left -= delta
		if hold_left < HOLD_TIME * 0.5 and _waves < 2:
			_reinforce(4)
		if hold_left < 10.0 and not _heli_on:
			_heli_on = true
			Sfx.loop("heli", true, -6.0)
		hud.set_extract(1.0 - hold_left / HOLD_TIME, on_pad)
		if hold_left <= 0.0:
			_finish(true)


func _reinforce(n: int) -> void:
	_waves += 1
	var pts := level.reinforcement_points.duplicate()
	pts.shuffle()
	for i in n + Game.settings.difficulty:
		var p: Vector3 = pts[i % pts.size()]
		var e := _spawn_enemy(p + Vector3(randf_range(-2, 2), 0.1, randf_range(-2, 2)), level.extraction_point, 6.0)
		e.alert(player.global_position)
	hud.kill_feed("敵方增援接近", false)


func _on_player_died() -> void:
	hud.banner("行動失敗", "你陣亡了")
	get_tree().create_timer(3.0).timeout.connect(func(): _finish(false))


func _finish(win: bool) -> void:
	if phase == "done":
		return
	phase = "done"
	Sfx.stop_all_loops()
	if win:
		hud.banner("撤離成功", "")
	var score := kills * 100 + headshots * 50 + intel_got * 500 + (3000 if win else 0)
	if win:
		score += maxi(0, 1500 - int(elapsed) * 3)
	var result := {
		"win": win, "kills": kills, "headshots": headshots, "intel": intel_got, "intel_total": intel_total,
		"time": elapsed, "accuracy": player.weapons.accuracy(), "score": score,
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
