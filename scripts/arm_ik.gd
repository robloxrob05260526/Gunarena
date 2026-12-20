class_name ArmIK
extends RefCounted
## Analytic two-bone arm IK for humanoid skeletons (profile bone names), used
## by RifleRig (third person) and FpArms (first person). Call from a
## SkeletonModifier3D's _process_modification; all vectors in skeleton space.

## Bones an arm solve needs, plus the body axes from the rest pose.
var b := {}
var up := Vector3.UP       ## skeleton-space up (hips -> head)
var fwd := Vector3.BACK    ## facing (feet -> toes)
var left := Vector3.RIGHT  ## character's left
var ok := false


func _init(sk: Skeleton3D) -> void:
	for n in ["Hips", "UpperChest", "Neck", "Head", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
			"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftFoot", "LeftToes"]:
		b[n] = sk.find_bone(n)
		if b[n] < 0:
			return
	var foot := sk.get_bone_global_rest(b.LeftFoot).origin
	up = (sk.get_bone_global_rest(b.Head).origin - sk.get_bone_global_rest(b.Hips).origin).normalized()
	fwd = sk.get_bone_global_rest(b.LeftToes).origin - foot
	fwd = (fwd - up * fwd.dot(up)).normalized()
	left = up.cross(fwd).normalized()
	ok = true


## Hand orientation: the rest (T-pose) hand turned so the fingers wrap a grip
## (right) or cup a handguard (left). dir = barrel direction, g_up = gun up,
## g_left = gun's left, all in skeleton space.
func hand_basis(sk: Skeleton3D, is_right: bool, dir: Vector3, g_up: Vector3, g_left: Vector3) -> Basis:
	var rest := sk.get_bone_global_rest(b.RightHand if is_right else b.LeftHand).basis.orthonormalized()
	var r_f := -left if is_right else left  # T-pose: fingers out sideways, palm down
	var r_n := -up
	var t_f: Vector3
	var t_n: Vector3
	if is_right:
		t_f = (dir * 0.55 - g_up * 0.75 + g_left * 0.25).normalized()
		t_n = g_left
	else:
		t_f = (dir * 0.75 + g_up * 0.35 - g_left * 0.35).normalized()
		t_n = (-g_left * 0.75 + g_up * 0.6).normalized()
	return (_frame(t_f, t_n) * _frame(r_f, r_n).inverse()) * rest


static func _frame(f: Vector3, n: Vector3) -> Basis:
	var nn := (n - f * n.dot(f)).normalized()
	return Basis(f, nn, f.cross(nn))


## Bends one arm ("Left" / "Right") so the wrist reaches target, elbow towards
## pole, and sets the hand to hand_b. Returns how far short the wrist stayed.
func solve(sk: Skeleton3D, side: String, target: Vector3, pole: Vector3, hand_b: Basis) -> float:
	var iu: int = b[side + "UpperArm"]
	var il: int = b[side + "LowerArm"]
	var ih: int = b[side + "Hand"]
	var parent := sk.get_bone_global_pose(b[side + "Shoulder"])
	var gu := sk.get_bone_global_pose(iu)
	var gl := sk.get_bone_global_pose(il)
	var gh := sk.get_bone_global_pose(ih)
	var a := gu.origin
	var l1 := a.distance_to(gl.origin)
	var l2 := gl.origin.distance_to(gh.origin)
	var to_t := target - a
	var reach := to_t.length()
	var d := clampf(reach, 0.05, (l1 + l2) * 0.999)
	var n := to_t.normalized()
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var perp := pole - n * pole.dot(n)
	perp = perp.normalized() if perp.length() > 0.001 else up
	var elbow := a + n * (l1 * cos_a) + perp * (l1 * sqrt(1.0 - cos_a * cos_a))
	var hand := a + n * d
	var q1 := Quaternion((gl.origin - a).normalized(), (elbow - a).normalized())
	var nu := Basis(q1) * gu.basis
	var cur_h := elbow + Basis(q1) * (gh.origin - gl.origin)
	var q2 := Quaternion((cur_h - elbow).normalized(), (hand - elbow).normalized())
	var nl := Basis(q2) * Basis(q1) * gl.basis
	var nu_t := Transform3D(nu.orthonormalized().scaled_local(gu.basis.get_scale()), a)
	var nl_t := Transform3D(nl.orthonormalized().scaled_local(gl.basis.get_scale()), elbow)
	var nh_t := Transform3D(hand_b.scaled_local(gh.basis.get_scale()), hand)
	sk.set_bone_pose_rotation(iu, (parent.affine_inverse() * nu_t).basis.get_rotation_quaternion())
	sk.set_bone_pose_rotation(il, (nu_t.affine_inverse() * nl_t).basis.get_rotation_quaternion())
	sk.set_bone_pose_rotation(ih, (nl_t.affine_inverse() * nh_t).basis.get_rotation_quaternion())
	return maxf(0.0, reach - d)
