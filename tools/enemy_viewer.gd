extends Node3D
## Debug: shows an AI soldier from the front and side, saves /tmp/enemy_*.jpg

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	var floor := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(20, 1, 20)
	cs.shape = bs
	cs.position.y = -0.5
	floor.add_child(cs)
	add_child(floor)
	var e := Enemy.new()
	e.setup(Vector3.ZERO, 0.1, null)
	add_child(e)
	e.set_physics_process(false)
	var anim_name: String = "aim"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--anim="):
			anim_name = a.substr(7)
	await get_tree().process_frame
	e._play(anim_name, 0.0)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40
	for v in [["front", Vector3(0, 1.2, -4.0)], ["side", Vector3(4.0, 1.2, 0)], ["top", Vector3(0.5, 3.5, -1.2)]]:
		cam.look_at_from_position(v[1], Vector3(0, 1.0, 0))
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/enemy_%s.jpg" % v[0], 0.9)
	get_tree().quit()
