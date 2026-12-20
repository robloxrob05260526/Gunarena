extends Node
## Smoke test: godot -- --autotest [--touch] [--out=DIR]
## Starts a match, plays scripted actions, saves screenshots and quits.

var out := "user://autotest"
var main: Node
var m: Match
var t := 0.0
var step := 0
var shots := []


func _ready() -> void:
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if "--touch" in OS.get_cmdline_user_args():
		Game.is_touch = true
	DirAccess.make_dir_recursive_absolute(out)
	Game.god_mode = true
	var menu := Menu.new()
	main.add_child(menu)
	await get_tree().create_timer(0.8).timeout
	_shot("menu")
	menu.queue_free()
	m = main.start_match()
	m.finished.connect(func(r): print("RESULT ", r))
	while m.phase == "loading":
		await get_tree().process_frame
	print("AUTOTEST loaded, enemies=", get_tree().get_nodes_in_group("enemies").size())
	await get_tree().create_timer(1.5).timeout
	_shot("spawn")
	var p := m.player
	# search a container
	for c in m.get_children():
		if c is Lootable:
			p.global_position = c.global_position + Vector3(0, 0.1, 1.6)
			await get_tree().create_timer(0.3).timeout
			p.start_search(c)
			await get_tree().create_timer(3.0).timeout
			print("AUTOTEST loot pack=", p.pack.items.size(), " value=", p.backpack_value())
			_shot("loot")
			p.close_search()
			m.inv.close()
			break
	p.global_position = m.level.player_spawn.origin
	# walk forward and fire a burst
	p.touch_move = Vector2(0, -1)
	await get_tree().create_timer(1.5).timeout
	p.touch_move = Vector2.ZERO
	p.touch_fire = true
	await get_tree().create_timer(0.25).timeout
	_shot("firing")
	await get_tree().create_timer(0.5).timeout
	p.touch_fire = false
	p.touch_aim = true
	await get_tree().create_timer(0.5).timeout
	_shot("ads")
	p.touch_aim = false
	p.weapons.reload()
	await get_tree().create_timer(0.7).timeout
	_shot("reload")
	await get_tree().create_timer(2.5).timeout
	# teleport near the warehouse and look at it
	p.global_position = Vector3(-10, 0.1, 10)
	p.rotation.y = deg_to_rad(80)
	await get_tree().create_timer(1.0).timeout
	_shot("warehouse")
	p.global_position = Vector3(8, 0.1, -14)
	p.rotation.y = 0.0
	await get_tree().create_timer(3.0).timeout
	_shot("yard")
	p.weapons.select(2)
	await get_tree().create_timer(0.6).timeout
	p.touch_aim = true
	await get_tree().create_timer(0.6).timeout
	_shot("scope")
	p.touch_aim = false
	p.throw_grenade()
	await get_tree().create_timer(3.2).timeout
	_shot("grenade")
	# close look at an enemy and each weapon
	var es := get_tree().get_nodes_in_group("enemies").filter(func(e): return not e.dead)
	if es.size() > 0:
		var e: Node3D = es[0]
		e.set_physics_process(false)
		p.global_position = e.global_position + Vector3(0, 0, 3.5)
		p.rotation.y = 0.0
		p.pitch = -8.0
		await get_tree().create_timer(0.8).timeout
		_shot("enemy_front")
		p.global_position = e.global_position + Vector3(3.5, 0, 0)
		p.rotation.y = deg_to_rad(90)
		await get_tree().create_timer(0.5).timeout
		_shot("enemy_side")
		e.set_physics_process(true)
	for i in 3:
		p.weapons.select(i)
		p.global_position = Vector3(0, 0.1, 30)
		p.rotation.y = 0.0
		p.pitch = 0.0
		await get_tree().create_timer(0.7).timeout
		await _shot("gun_%d_hip" % i)
		p.touch_aim = true
		await get_tree().create_timer(1.2).timeout
		await _shot("gun_%d_ads" % i)
		var vm: Node3D = p.weapons.slots[i].node
		print("AUTOTEST vm ", i, " pos=", vm.position, " gun=", vm.get_node("Gun").position, " ads=", p.weapons.ads, " sight=", vm.get_meta("sight_y"))
		p.touch_aim = false
	if "--guns" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	# let the AI fight for a while
	await get_tree().create_timer(6.0).timeout
	_shot("combat")
	print("AUTOTEST hp=", p.hp, " kills=", m.kills, " shots=", p.weapons.shots_fired, " phase=", m.phase)
	print("AUTOTEST done")
	get_tree().quit()


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_jpg(out.path_join(name + ".jpg"), 0.85)
		print("AUTOTEST shot ", name)
