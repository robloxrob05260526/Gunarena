extends Node3D
## Debug: builds only the level and saves views. godot res://tools/scenery.tscn -- --sky=160 --sun=-38,35

func _ready() -> void:
	if "--q3" in OS.get_cmdline_user_args():
		Game.settings.quality = 3
	var lvl := Level.new()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sky="):
			lvl.sky_yaw = float(a.substr(6))
	add_child(lvl)
	lvl.build()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sun="):
			var v := a.substr(6).split_floats(",")
			lvl.sun.rotation_degrees = Vector3(v[0], v[1], 0)
	var cam := Camera3D.new()
	cam.fov = 75
	add_child(cam)
	var views := [
		["spawn", Vector3(0, 1.6, 52), Vector3(0, 1.4, 0)],
		["yard", Vector3(8, 1.6, -14), Vector3(4, 1.5, -40)],
		["warehouse", Vector3(-20, 1.6, 0), Vector3(-40, 2.0, -4)],
		["office", Vector3(14, 1.6, 14), Vector3(32, 2.5, 4)],
		["guard", Vector3(2, 1.7, 56), Vector3(12, 1.8, 48)],
		["overview", Vector3(0, 95, 45), Vector3(0, 0, 0)],
		["shed", Vector3(-30, 1.7, 30), Vector3(-44, 2.0, 40)],
		["workshop", Vector3(34, 1.7, 28), Vector3(50, 3.0, 14)],
		["south", Vector3(0, 1.7, 50), Vector3(-6, 1.5, 30)],
		["inside", Vector3(-24, 1.6, 6), Vector3(-40, 1.5, -6)],
	]
	var to_sun := lvl.sun.global_basis.z.normalized()
	views.append(["sun", Vector3(0, 2, 0), Vector3(0, 2, 0) + to_sun * 10.0])
	views.append(["parking", Vector3(-6, 1.7, 50), Vector3(-20, 1.0, 40)])
	if "--card" in OS.get_cmdline_user_args():
		views = [["card", Vector3(-38, 20, 44), Vector3(12, 0, -12)]]
	if "--sky-probe" in OS.get_cmdline_user_args():
		views.clear()
		for i in 8:
			var a := TAU * i / 8.0
			views.append(["probe%d" % i, Vector3(0, 30, 0), Vector3(0, 30, 0) + Vector3(sin(a), 0.8, -cos(a))])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--views="):
			var keep := a.substr(8).split(",")
			views = views.filter(func(v): return v[0] in keep)
	for v in views:
		cam.look_at_from_position(v[1], v[2])
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("/tmp/scn_%s.jpg" % v[0], 0.88)
		print("DRAWCALLS ", v[0], " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " objects ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
	get_tree().quit()
