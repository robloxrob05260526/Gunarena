extends SceneTree
## Bakes Gray-arena's rifle clips (tools/bake_src/soldier_anim.json, keyed on the
## Mixamo bones of tools/bake_src/soldier_raw.glb) onto other humanoids.
##   godot --headless -s res://tools/import/bake_ga_anims.gd -- res://a.glb=res://assets/anim/a.res ...
## Each target must be imported with a humanoid bone map (GeneralSkeleton).
## Transfer is done in world space: every bone keeps its own rest and copies
## the source bone's rotation away from the T-pose, so the target's own
## proportions are kept (Godot's mesh retarget stretched the Mixamo soldier).
## The hip height is scaled by leg length.

const SRC := "res://tools/bake_src/soldier_raw.glb"
const JSON_PATH := "res://tools/bake_src/soldier_anim.json"
const MIXAMO_MAP := "res://assets/models/characters/bone_map_mixamo.tres"
const NAMES := {"Idle": "idle", "Walk": "walk", "Jog": "jog", "Sprint": "sprint",
	"CrIdle": "crouch", "CrWalk": "crouch_walk", "Air": "air", "Death": "death"}


func _init() -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(JSON_PATH))
	var src: Node3D = (load(SRC) as PackedScene).instantiate()
	var ss: Skeleton3D = src.find_child("*Skeleton*", true, false)
	var bmap: BoneMap = load(MIXAMO_MAP)
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split("=")
		var tgt: Node3D = (load(parts[0]) as PackedScene).instantiate()
		var ts: Skeleton3D = tgt.find_child("GeneralSkeleton", true, false)
		var lib := AnimationLibrary.new()
		for clip in NAMES:
			lib.add_animation(NAMES[clip], _bake(J.clips[clip], ss, ts, bmap, tgt, clip != "Death"))
		var err := ResourceSaver.save(lib, parts[1], ResourceSaver.FLAG_COMPRESS)
		print(parts[1], " ", err)
		tgt.free()
	src.free()
	quit()


static func _scene_xf(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n and n != root:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t


static func _dec(b64: String, sc: float) -> PackedFloat32Array:
	var raw := Marshalls.base64_to_raw(b64)
	var out := PackedFloat32Array()
	out.resize(raw.size() / 2)
	for i in out.size():
		out[i] = raw.decode_s16(i * 2) / sc
	return out


func _bake(c: Dictionary, ss: Skeleton3D, ts: Skeleton3D, bmap: BoneMap, tgt: Node3D, loop: bool) -> Animation:
	var n := int(c.n)
	var dur := float(c.d)
	var sx := _scene_xf(ss, ss.owner)
	var tx := _scene_xf(ts, tgt)
	# turn the source so it faces the same way as the target (toes direction)
	var sfw := sx.basis * (ss.get_bone_global_rest(ss.find_bone("mixamorig_LeftToeBase")).origin - ss.get_bone_global_rest(ss.find_bone("mixamorig_LeftFoot")).origin)
	var tfw := tx.basis * (ts.get_bone_global_rest(ts.find_bone("LeftToes")).origin - ts.get_bone_global_rest(ts.find_bone("LeftFoot")).origin)
	var yaw := atan2(tfw.x, tfw.z) - atan2(sfw.x, sfw.z)
	sx = Transform3D(Basis(Vector3.UP, yaw), Vector3.ZERO) * sx
	var sb := sx.basis.orthonormalized()
	var tb := tx.basis.orthonormalized()
	# source tracks by bone index
	var sq := {}
	for b in c.q:
		var i := ss.find_bone("mixamorig_" + b)
		if i >= 0:
			sq[i] = _dec(c.q[b], 32767.0)
	var sf := {}
	if c.has("f"):
		for b in c.f:
			var i := ss.find_bone("mixamorig_" + b)
			if i >= 0:
				var q: Array = c.f[b]
				sf[i] = Quaternion(q[0], q[1], q[2], q[3]).normalized()
	var sp := _dec(c.p, 100.0)
	var s_hips := ss.find_bone("mixamorig_Hips")
	var t_hips := ts.find_bone("Hips")
	# rest orientations in scene space
	var s_rest := []
	s_rest.resize(ss.get_bone_count())
	for i in ss.get_bone_count():
		s_rest[i] = (sb * ss.get_bone_global_rest(i).basis.orthonormalized()).get_rotation_quaternion()
	var t_rest := []
	t_rest.resize(ts.get_bone_count())
	var t_src := []
	t_src.resize(ts.get_bone_count())
	for i in ts.get_bone_count():
		t_rest[i] = (tb * ts.get_bone_global_rest(i).basis.orthonormalized()).get_rotation_quaternion()
		var bn := ts.get_bone_name(i)
		var m := String(bmap.get_skeleton_bone_name(bn)) if bmap.profile.find_bone(bn) >= 0 else ""
		t_src[i] = ss.find_bone(m) if m != "" else -1
	# leg length ratio for the hip track
	var s_h := (sx * ss.get_bone_global_rest(s_hips).origin).y - (sx * ss.get_bone_global_rest(ss.find_bone("mixamorig_LeftFoot")).origin).y
	var t_h := (tx * ts.get_bone_global_rest(t_hips).origin).y - (tx * ts.get_bone_global_rest(ts.find_bone("LeftFoot")).origin).y
	var ratio := t_h / s_h

	var anim := Animation.new()
	anim.length = dur
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tracks := {}
	for i in ts.get_bone_count():
		if t_src[i] >= 0:
			var tr := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(tr, "%GeneralSkeleton:" + ts.get_bone_name(i))
			tracks[i] = tr
	var hp := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(hp, "%GeneralSkeleton:Hips")

	var sg := []
	sg.resize(ss.get_bone_count())
	var tg := []
	tg.resize(ts.get_bone_count())
	for f in n:
		var time := minf(dur, f / 30.0)
		# source globals (bones are ordered parent-first)
		for i in ss.get_bone_count():
			var lq: Quaternion
			if sq.has(i):
				var v: PackedFloat32Array = sq[i]
				lq = Quaternion(v[f * 4], v[f * 4 + 1], v[f * 4 + 2], v[f * 4 + 3]).normalized()
			elif sf.has(i):
				lq = sf[i]
			else:
				lq = ss.get_bone_rest(i).basis.get_rotation_quaternion()
			var p := ss.get_bone_parent(i)
			sg[i] = (sg[p] if p >= 0 else sb.get_rotation_quaternion()) * lq
		for i in ts.get_bone_count():
			var p := ts.get_bone_parent(i)
			var pg: Quaternion = tg[p] if p >= 0 else tb.get_rotation_quaternion()
			if t_src[i] >= 0:
				var s: int = t_src[i]
				tg[i] = (sg[s] * (s_rest[s] as Quaternion).inverse() * t_rest[i]).normalized()
				anim.rotation_track_insert_key(tracks[i], time, (pg.inverse() * tg[i]).normalized())
			else:
				tg[i] = pg * ts.get_bone_rest(i).basis.get_rotation_quaternion()
		# hips: source scene position scaled by leg length; ground stays at y = 0
		var tpos := (sx * Vector3(sp[f * 3], sp[f * 3 + 1], sp[f * 3 + 2])) * ratio
		var local := tx.affine_inverse() * tpos
		var hpar := ts.get_bone_parent(t_hips)
		if hpar >= 0:
			local = ts.get_bone_global_rest(hpar).affine_inverse() * local
		anim.position_track_insert_key(hp, time, local)
	return anim
