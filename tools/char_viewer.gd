extends Node3D
## Debug: godot res://tools/char_viewer.tscn -- --models=a.glb,b.glb --anim=Walk_Loop --t=0.3 --out=/tmp/c
## Retargeted humanoids side by side, all playing one Quaternius UAL clip;
## saves <out>_front.jpg and <out>_side.jpg.

func _ready() -> void:
	var models: PackedStringArray = ["rocketbox/military_male_04.glb"]
	var anim_name := "Idle_Loop"
	var t := 0.3
	var out := "/tmp/char"
	var lib_path := "res://assets/anim/rb04_rifle.res"
	var rig := -1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--models="): models = a.substr(9).split(",")
		elif a.begins_with("--anim="): anim_name = a.substr(7)
		elif a.begins_with("--t="): t = a.substr(4).to_float()
		elif a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--lib="): lib_path = a.substr(6)
		elif a.begins_with("--rig="): rig = a.substr(6).to_float()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.75)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	add_child(sun)
	var lib: AnimationLibrary = load(lib_path)
	var x := -(models.size() - 1) * 0.5
	for m in models:
		var inst: Node3D = (load("res://assets/models/" + m) as PackedScene).instantiate()
		add_child(inst)
		inst.position = Vector3(x, 0, 0)
		var sk: Skeleton3D = inst.find_child("GeneralSkeleton", true, false)
		if sk:
			print(m, " motion_scale ", sk.motion_scale)
		x += 1.0
		if anim_name != "rest" and lib:
			var ap := AnimationPlayer.new()
			inst.add_child(ap)
			ap.add_animation_library("", lib)
			ap.play(anim_name)
			if rig >= 0.0 and sk:
				var r := RifleRig.new()
				r.shoulder = rig
				r.gun = Assets.model("tp_ak")
				add_child(r.gun)
				r.gun.top_level = true
				sk.add_child(r)
			ap.seek(t, true)
			ap.pause()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30
	var w := models.size() * 1.0
	for v in [["front", Vector3(-0.9 * w, 1.5, 1.4 + w * 0.9)], ["side", Vector3(1.2 * w + 0.6, 1.5, 1.0 + w)], ["top", Vector3(0.01, 4.0, 0.3)], ["rside", Vector3(-2.5, 1.4, 0.01)]]:
		cam.look_at_from_position(v[1], Vector3(0, 1.0, 0))
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s_%s.jpg" % [out, v[0]], 0.9)
	get_tree().quit()
