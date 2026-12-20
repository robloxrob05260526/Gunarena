extends Node3D
## Debug: godot res://tools/fp_viewer.tscn -- [--gun=ak] [--out=/tmp/fp]
## First-person arms on a view-model gun: <out>_hip.jpg, <out>_ads.jpg and
## <out>_ext.jpg (outside view of the arms rig).

func _ready() -> void:
	var gid := "ak"
	var out := "/tmp/fp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gun="): gid = a.substr(6)
		elif a.begins_with("--out="): out = a.substr(6)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	add_child(sun)
	var d: Dictionary
	for x in WeaponDefs.LIST:
		if x.id == gid:
			d = x
	var cam := Camera3D.new()
	cam.near = 0.03
	cam.fov = 78
	cam.rotation.x = -0.05
	cam.position = Vector3(0, 1.6, 0)
	add_child(cam)
	var wm := WeaponManager.new()
	var node := wm._make_view_model(d)
	cam.add_child(node)
	node.position = d.hip_pos
	var arms := FpArms.create(cam) if not OS.has_environment("NO_ARMS") else FpArms.new()
	arms.gun = node.get_node("Gun")
	arms.grip_r = d.grip_r
	arms.grip_l = d.grip_l
	for v in ["hip", "ads", "ext"]:
		if v == "ads":
			node.position = Vector3(0, -float(node.get_meta("sight_y", 0.1)), d.ads_z)
		if v == "ext":
			node.position = d.hip_pos
			var c2 := Camera3D.new()
			add_child(c2)
			c2.look_at_from_position(Vector3(1.4, 2.0, 0.6), Vector3(0, 1.35, -0.2))
			c2.current = true
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [out, v], 0.9)
	get_tree().quit()
