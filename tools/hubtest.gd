extends Node
## Economy smoke test: godot -- --hubtest [--touch] [--out=DIR]
## Fresh profile, lobby pages, buy/equip/ammo, a raid with searching, an
## enemy kill and body loot, extraction, and the after-raid report.

var out := "user://hubtest"
var main: Node


func _ready() -> void:
	main = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	if "--touch" in OS.get_cmdline_user_args():
		Game.is_touch = true
	DirAccess.make_dir_recursive_absolute(out)
	Game.god_mode = true
	Profile.fresh()
	Profile.save()
	var menu := Menu.new()
	main.add_child(menu)
	await _wait(0.6)
	await _shot("hub_deploy")
	menu._show_page("stash")
	menu._select(Profile.stash.items[0], "stash")
	await _wait(0.3)
	await _shot("hub_stash")
	menu._market_cat = "armor"
	menu._show_page("market")
	await _wait(0.3)
	await _shot("hub_market")
	print("HUBTEST buy a3: '", Profile.buy("a3"), "' money=", Profile.money)
	for it in Profile.stash.items.duplicate():
		if it.k == "a3" or it.k == "ar" or it.k == "b2":
			print("HUBTEST equip ", it.k, " ", Profile.equip(it, Profile.stash))
	print("HUBTEST buy b2: '", Profile.buy("b2"), "'")
	for it in Profile.stash.items.duplicate():
		if it.k == "b2":
			print("HUBTEST equip b2 ", Profile.equip(it, Profile.stash), " pack=", Profile.pack.w, "x", Profile.pack.h)
	print("HUBTEST ammo: ", Profile.auto_ammo())
	print("HUBTEST guns=", Profile.guns().map(func(g): return g.k), " 556 in pack=", Items.ammo_count(Profile.pack, "556"), " 762 in pack=", Items.ammo_count(Profile.pack, "762x39"))
	menu._show_page("deploy")
	await _wait(0.3)
	await _shot("hub_deploy2")
	menu.queue_free()
	var m: Match = main.start_match()
	m.finished.connect(func(r): print("HUBTEST RESULT ", r))
	while m.phase == "loading":
		await get_tree().process_frame
	var p := m.player
	print("HUBTEST raid guns=", p.weapons.guns.size(), " ammo=", p.weapons.slot().ammo, " reserve=", p.weapons.slot().reserve, " armor=", p.armor.k if p.armor else "none")
	await _wait(1.0)
	# shoot a little and reload from the backpack
	p.touch_fire = true
	await _wait(0.6)
	p.touch_fire = false
	var before: int = Items.ammo_count(p.pack, p.weapons.slot().cal)
	p.weapons.reload()
	await _wait(3.2)
	print("HUBTEST reload ammo=", p.weapons.slot().ammo, " pack rounds ", before, "->", Items.ammo_count(p.pack, p.weapons.slot().cal))
	# search a safe
	var target: Lootable = null
	for c in m.get_children():
		if c is Lootable and c.kind == "safe":
			target = c
			break
	p.global_position = target.global_position + Vector3(0, 0.1, 1.4)
	await _wait(0.3)
	target.interact(p)
	await _wait(1.6)
	await _shot("raid_search")
	await _wait(4.0)
	await _shot("raid_searched")
	m.inv._take_all()
	print("HUBTEST took, pack value=", Items.grid_value(p.pack), " items=", p.pack.items.size())
	m.close_inventory()
	# kill an enemy and loot the body
	var e: Enemy = get_tree().get_nodes_in_group("enemies")[0]
	print("HUBTEST enemy armor=", e.armor_lv, " helmet=", e.helmet_lv, " ammo=", e.ammo_lv, " gun=", e.gun_key)
	var hp0: float = e.hp
	e.take_hit(30.0, e.global_position + Vector3(0, 1.2, 0), Vector3.FORWARD, 2.0, p, 1)
	print("HUBTEST 30 dmg lv1 ammo vs armor ", e.armor_lv, " -> hp ", hp0, "->", e.hp, " armor dur ", e.armor_dur)
	e.take_hit(500.0, e.global_position + Vector3(0, 1.2, 0), Vector3.FORWARD, 2.0, p, 6)
	await _wait(0.5)
	var body: Lootable = null
	for c in m.get_children():
		if c is Lootable and c.kind == "body":
			body = c
	print("HUBTEST body items=", body.grid.items.map(func(it): return it.k))
	p.global_position = body.global_position + Vector3(0, 0.1, 1.2)
	body.interact(p)
	await _wait(5.0)
	await _shot("raid_body")
	m.close_inventory()
	m.open_inventory()
	await _wait(0.4)
	await _shot("raid_inventory")
	m.close_inventory()
	# player armour takes hits
	var dur0: float = p.armor.dur
	Game.god_mode = false
	p.take_damage(20.0, p.global_position + Vector3(5, 0, 0), false, 1)
	print("HUBTEST player hp=", p.hp, " armor dur ", dur0, "->", p.armor.dur)
	Game.god_mode = true
	p.hp = 40.0
	p.start_heal()
	print("HUBTEST healing with ", p.heal_item.get("k", "none"))
	await _wait(3.0)
	print("HUBTEST hp after heal=", p.hp)
	Game.god_mode = true
	await _shot("raid_hud")
	# extract by boat
	p.global_position = m.level.extract_points[1].pos + Vector3(0, 0.2, 0)
	await _wait(10.0)
	await _wait(3.0)
	await _shot("result")
	print("HUBTEST profile money=", Profile.money, " eq main=", Profile.eq.main.k if Profile.eq.main else "none", " stash=", Profile.stash.items.size(), " pack=", Profile.pack.items.size())
	get_tree().quit()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_jpg(out.path_join(name + ".jpg"), 0.85)
		print("HUBTEST shot ", name)
