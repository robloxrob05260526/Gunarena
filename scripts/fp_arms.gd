class_name FpArms
extends SkeletonModifier3D
## First-person arms: the player's own soldier model (same as the lobby
## operator) placed under the camera with its head and legs folded away, both
## hands solved onto the current view-model gun every frame.

## The node that holds the gun model (model space: muzzle at the origin,
## stock towards +Z); grip_r / grip_l are in that space.
var gun: Node3D
var grip_r := Vector3(0, -0.07, 0.6)
var grip_l := Vector3(0, -0.03, 0.29)
## Reload: the left hand goes to this point (global) by this weight.
var left_target := Vector3.ZERO
var left_weight := 0.0

var _ik: ArmIK
var _hide := []
var _fingers := {}  # bone -> rotation: the rifle grip from the baked idle clip


## Builds the arms under parent (camera space). right_shoulder is where the
## right shoulder joint sits relative to the camera; blade turns the body so
## the left shoulder comes forward, as in a rifle stance.
static func create(parent: Node3D, right_shoulder := Vector3(0.19, -0.23, 0.13), blade := 0.6) -> FpArms:
	var inst := Assets.model("soldier_04")
	if inst == null:
		return null
	var sk: Skeleton3D = inst.find_child("GeneralSkeleton", true, false)
	if sk == null:
		inst.queue_free()
		return null
	parent.add_child(inst)
	inst.name = "FpArms"
	for c in inst.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# model faces +Z; turn it to face -Z (camera forward), bladed
	var basis := Basis(Vector3.UP, PI - blade)
	var sk_xf := Transform3D.IDENTITY
	var n: Node = sk
	while n and n != inst:
		sk_xf = (n as Node3D).transform * sk_xf
		n = n.get_parent()
	var sh := sk_xf * sk.get_bone_global_rest(sk.find_bone("RightUpperArm")).origin
	inst.transform = Transform3D(basis, right_shoulder - basis * sh)
	var arms := FpArms.new()
	sk.add_child(arms)
	return arms


func _ready() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	_ik = ArmIK.new(sk)
	for bn in ["Neck", "LeftUpperLeg", "RightUpperLeg"]:
		var i := sk.find_bone(bn)
		if i >= 0:
			_hide.append(i)
	var lib: AnimationLibrary = load("res://assets/anim/rb04_rifle.res")
	var a := lib.get_animation("idle") if lib else null
	if a:
		for t in a.get_track_count():
			var bn := String(a.track_get_path(t).get_concatenated_subnames())
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and ("Thumb" in bn or "Index" in bn or "Middle" in bn or "Ring" in bn or "Little" in bn):
				var i := sk.find_bone(bn)
				if i >= 0:
					_fingers[i] = a.rotation_track_interpolate(t, 0.0)


func _process_modification() -> void:
	var sk := get_skeleton()
	if _ik == null or not _ik.ok or gun == null:
		return
	for i in _hide:
		sk.set_bone_pose_scale(i, Vector3.ONE * 0.001)
	for i in _fingers:
		sk.set_bone_pose_rotation(i, _fingers[i])
	var inv := sk.global_transform.affine_inverse()
	var gt := inv * gun.global_transform
	var gb := gt.basis.orthonormalized()
	var dir := -gb.z
	var g_up := gb.y
	var g_left := -gb.x
	var up := _ik.up
	var tr := gt * (grip_r + Vector3(-0.012, 0.03, 0.07))
	var tl := gt * (grip_l + Vector3(-0.045, -0.04, 0.075))
	var hl := _ik.hand_basis(sk, false, dir, g_up, g_left)
	if left_weight > 0.0:
		var lt := inv * left_target
		tl = tl.lerp(lt, left_weight)
		# palm turns up under the magazine
		hl = hl.slerp(_ik.hand_basis(sk, false, -g_up * 0.3 + dir * 0.7, dir * -0.2 + g_up, g_left), left_weight)
	_ik.solve(sk, "Right", tr, -g_left * 1.0 - up * 1.2, _ik.hand_basis(sk, true, dir, g_up, g_left))
	_ik.solve(sk, "Left", tl, -up * 1.0 + g_left * 0.4, hl)
