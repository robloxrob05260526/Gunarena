extends Node3D
## Debug: godot res://tools/model_viewer.tscn -- --models=a.gltf,b.fbx --out=/tmp/x.jpg
## Shows models side by side with axis markers (red +X, green +Y, blue -Z) and saves a screenshot.

func _ready() -> void:
	var models := []
	var out := "/tmp/viewer.jpg"
	var cam_pos := Vector3(0, 1.2, 3.0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--models="):
			models = a.substr(9).split(",")
		if a.begins_with("--out="):
			out = a.substr(6)
		if a.begins_with("--cam="):
			var v = a.substr(6).split_floats(",")
			cam_pos = Vector3(v[0], v[1], v[2])
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.55, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	add_child(sun)
	var x := -(models.size() - 1) * 0.6
	for m in models:
		var ps: PackedScene = load("res://assets/models/" + m)
		var inst: Node3D = ps.instantiate()
		inst.position = Vector3(x, 1.0, 0)
		add_child(inst)
		for ax in [[Vector3(0.3, 0.004, 0.004), Vector3(0.15, 0, 0), Color.RED], [Vector3(0.004, 0.3, 0.004), Vector3(0, 0.15, 0), Color.GREEN], [Vector3(0.004, 0.004, 0.3), Vector3(0, 0, -0.15), Color.BLUE]]:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = ax[0]
			mi.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = ax[2]
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mi.material_override = mat
			mi.position = inst.position + ax[1]
			add_child(mi)
		x += 1.2
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(cam_pos, Vector3(0, 1.0, 0))
	cam.fov = 50
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out, 0.9)
	get_tree().quit()
