extends Node
## Shooting test: godot -- --guntest
## 1) move with the stick pushed into sprint while holding fire: must shoot and keep moving
## 2) aimed full-auto spray at a wall 25 m away, no compensation: prints each impact
##    as degrees from the starting aim point, then checks the sights drift back.

var hits: Array = []


func _ready() -> void:
	Game.god_mode = true
	Game.is_touch = true
	var m: Match = get_parent().start_match()
	while m.phase == "loading":
		await get_tree().process_frame
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var p := m.player
	var w := p.weapons
	w.bullet_landed.connect(func(pos): hits.append(pos))
	await get_tree().create_timer(0.5).timeout
	# --- walk and shoot
	p.global_position = Vector3(0, 0.1, 52)
	p.rotation.y = 0.0
	var tc: TouchControls = null
	for n in get_tree().root.find_children("*", "TouchControls", true, false):
		tc = n
	# push the virtual stick past the sprint edge, as a thumb would
	tc._stick_active = true
	tc._stick_vec = Vector2(0, -1.5)
	await get_tree().create_timer(0.8).timeout
	var sprint_before := p.sprinting
	var start := p.global_position
	var shots0 := w.shots_fired
	p.touch_fire = true
	await get_tree().create_timer(1.2).timeout
	print("GUNTEST walkshoot sprint_before=", sprint_before, " sprinting_while_firing=", p.sprinting,
		" shots=", w.shots_fired - shots0, " moved=", snappedf(start.distance_to(p.global_position), 0.01),
		" speed=", snappedf(Vector2(p.velocity.x, p.velocity.z).length(), 0.01))
	p.touch_fire = false
	tc._stick_active = false
	tc._stick_vec = Vector2.ZERO
	await get_tree().create_timer(0.6).timeout
	# --- spray test
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(40, 30, 1)
	cs.shape = bs
	wall.add_child(cs)
	wall.position = Vector3(0, 5, 52 - 25.5)
	m.add_child(wall)
	for wi in 2:
		w.select(wi)
		w.slots[wi].ammo = w.defs[wi].mag
		p.global_position = Vector3(0, 0.1, 52)
		p.rotation.y = 0.0
		p.pitch = 0.0
		p.touch_aim = true
		await get_tree().create_timer(1.0).timeout
		var cam := p.camera
		var origin := cam.global_position
		var aim0 := -cam.global_basis.z
		var pitch0 := p.pitch
		var yaw0 := p.rotation.y
		hits.clear()
		p.touch_fire = true
		await get_tree().create_timer(30.0 * 60.0 / float(w.def().rpm) + 0.1).timeout
		p.touch_fire = false
		var peak := p.pitch - pitch0
		await get_tree().create_timer(0.1).timeout
		var pts := []
		for h in hits:
			var dir: Vector3 = (h - origin).normalized()
			var yaw := rad_to_deg(atan2(dir.x, -dir.z)) - rad_to_deg(atan2(aim0.x, -aim0.z))
			var pit := rad_to_deg(asin(dir.y)) - rad_to_deg(asin(aim0.y))
			pts.append("%.2f,%.2f" % [yaw, pit])
		await get_tree().create_timer(1.2).timeout
		print("GUNTEST spray ", w.def().id, " hits=", hits.size(), " peak_pitch=", snappedf(peak, 0.01),
			" after_recover_pitch=", snappedf(p.pitch - pitch0, 0.01), " yaw_left=", snappedf(rad_to_deg(p.rotation.y - yaw0), 0.01))
		print("GUNTEST pts ", w.def().id, " ", " ".join(pts))
		p.touch_aim = false
		w.slots[wi].ammo = w.defs[wi].mag
	get_tree().quit()
