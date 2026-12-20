class_name RifleRig
extends SkeletonModifier3D
## Holds a third-person rifle on a humanoid (GeneralSkeleton, profile bone names).
## Runs after the animation each frame: the stock is set into the right
## shoulder, the barrel points along the body (pitched by aim_pitch, dropped
## to low ready when shoulder < 1), and both arms are bent onto the gun with an
## analytic two-bone IK so the clips only drive legs, hips, spine and head.
##
## Third-person gun models: muzzle at the origin, stock towards +Z.

## The gun node (top_level, its transform is written here).
var gun: Node3D
## Radians, + looks up.
var aim_pitch := 0.0
## 0 = low ready (barrel down), 1 = shouldered and aimed.
var shoulder := 0.0
## Recoil / flinch, decayed by the owner (1 = one shot).
var kick := 0.0
## Stock length of the gun model along +Z.
var gun_length := 0.88

# grip points in gun space (tuned for guns/tp/ar.glb and k47.glb)
const GRIP_R := Vector3(0.0, -0.035, 0.6)
const GRIP_L := Vector3(0.0, -0.045, 0.3)

var _b := {}
var _fwd := Vector3.FORWARD
var _up := Vector3.UP
var _left := Vector3.LEFT
var _ok := false


func _ready() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for n in ["UpperChest", "Neck", "Head", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand",
			"LeftShoulder", "LeftUpperArm", "LeftLowerArm", "LeftHand", "LeftFoot", "LeftToes", "Hips"]:
		_b[n] = sk.find_bone(n)
		if _b[n] < 0:
			return
	# body axes in skeleton space, from the rest pose
	var foot := sk.get_bone_global_rest(_b.LeftFoot).origin
	var toes := sk.get_bone_global_rest(_b.LeftToes).origin
	_up = (sk.get_bone_global_rest(_b.Head).origin - sk.get_bone_global_rest(_b.Hips).origin).normalized()
	_fwd = (toes - foot)
	_fwd = (_fwd - _up * _fwd.dot(_up)).normalized()
	_left = _up.cross(_fwd).normalized()
	_ok = true


func _process_modification() -> void:
	var sk := get_skeleton()
	if not _ok or sk == null:
		return
	var chest := sk.get_bone_global_pose(_b.UpperChest)
	var sh_r := sk.get_bone_global_pose(_b.RightUpperArm).origin
	# body turn from the animation (keep yaw only, so the gun stays level)
	var cf := chest.basis * (sk.get_bone_global_rest(_b.UpperChest).basis.inverse() * _fwd)
	cf = (cf - _up * cf.dot(_up)).normalized()
	if cf.length() < 0.5:
		cf = _fwd
	var left := _up.cross(cf).normalized()
	# barrel direction: aim pitch blended towards a low ready
	var pitch := lerpf(-0.55, aim_pitch, shoulder) + kick * 0.05
	var dir := (cf * cos(pitch) + _up * sin(pitch)).normalized()
	dir = dir.rotated(_up, lerpf(0.25, 0.04, shoulder))  # low ready angles across the body
	var z := -dir
	var x := _up.cross(z).normalized()
	var y := z.cross(x)
	var gb := Basis(x, y, z)
	# stock butt in the shoulder pocket, a little in towards the chest
	var butt := sh_r + left * lerpf(0.06, 0.04, shoulder) + cf * lerpf(0.27, 0.22, shoulder) - _up * lerpf(0.08, 0.03, shoulder)
	butt -= dir * kick * 0.035
	var gt := Transform3D(gb, butt - gb * Vector3(0, 0.0, gun_length))
	if gun:
		gun.global_transform = sk.global_transform * gt
	# hands: wrist targets just behind each grip point
	var tr := gt * (GRIP_R + Vector3(-0.015, 0.035, 0.07))
	var tl := gt * (GRIP_L + Vector3(0.02, -0.04, 0.035))
	var right := -left
	_arm(sk, "Right", tr, right * 1.0 - _up * 0.9, _hand_basis(dir, left, gb, true))
	_arm(sk, "Left", tl, -_up * 1.0 + left * 0.35 - cf * 0.2, _hand_basis(dir, left, gb, false))


## Hand orientation in skeleton space: the rest hand frame turned so the
## fingers wrap the grip (right) or cup the handguard (left).
func _hand_basis(dir: Vector3, left: Vector3, gb: Basis, is_right: bool) -> Basis:
	var sk := get_skeleton()
	var hand: int = _b.RightHand if is_right else _b.LeftHand
	var rest := sk.get_bone_global_rest(hand).basis.orthonormalized()
	# in the T-pose the fingers point out sideways and the palm faces down
	var r_f := -_left if is_right else _left
	var r_n := -_up
	var t_f: Vector3
	var t_n: Vector3
	if is_right:
		t_f = (dir * 0.55 - gb.y * 0.75 + left * 0.25).normalized()
		t_n = left
	else:
		t_f = (dir * 0.45 - left * 0.8 + gb.y * 0.1).normalized()
		t_n = (gb.y * 0.8 - left * 0.3).normalized()
	var from := _frame(r_f, r_n)
	var to := _frame(t_f, t_n)
	return (to * from.inverse()) * rest


static func _frame(f: Vector3, n: Vector3) -> Basis:
	var nn := (n - f * n.dot(f)).normalized()
	return Basis(f, nn, f.cross(nn))


func _arm(sk: Skeleton3D, side: String, target: Vector3, pole: Vector3, hand_basis: Basis) -> void:
	var iu: int = _b[side + "UpperArm"]
	var il: int = _b[side + "LowerArm"]
	var ih: int = _b[side + "Hand"]
	var parent := sk.get_bone_global_pose(_b[side + "Shoulder"])
	var gu := sk.get_bone_global_pose(iu)
	var gl := sk.get_bone_global_pose(il)
	var gh := sk.get_bone_global_pose(ih)
	var a := gu.origin
	var l1 := a.distance_to(gl.origin)
	var l2 := gl.origin.distance_to(gh.origin)
	var to_t := target - a
	var d := clampf(to_t.length(), 0.05, (l1 + l2) * 0.999)
	var n := to_t.normalized()
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var perp := pole - n * pole.dot(n)
	perp = perp.normalized() if perp.length() > 0.001 else _up
	var elbow := a + n * (l1 * cos_a) + perp * (l1 * sqrt(1.0 - cos_a * cos_a))
	var hand := a + n * d
	# upper arm: swing the bone onto the elbow
	var q1 := Quaternion((gl.origin - a).normalized(), (elbow - a).normalized())
	var nu := Basis(q1) * gu.basis
	# lower arm follows, then swings onto the wrist
	var gl_o := elbow
	var cur_h := gl_o + Basis(q1) * (gh.origin - gl.origin)
	var q2 := Quaternion((cur_h - gl_o).normalized(), (hand - gl_o).normalized())
	var nl := Basis(q2) * Basis(q1) * gl.basis
	var u_scale := gu.basis.get_scale()
	var l_scale := gl.basis.get_scale()
	var h_scale := gh.basis.get_scale()
	var nu_t := Transform3D(nu.orthonormalized().scaled_local(u_scale), a)
	var nl_t := Transform3D(nl.orthonormalized().scaled_local(l_scale), gl_o)
	var nh_t := Transform3D(hand_basis.scaled_local(h_scale), hand)
	sk.set_bone_pose_rotation(iu, (parent.affine_inverse() * nu_t).basis.get_rotation_quaternion())
	sk.set_bone_pose_rotation(il, (nu_t.affine_inverse() * nl_t).basis.get_rotation_quaternion())
	sk.set_bone_pose_rotation(ih, (nl_t.affine_inverse() * nh_t).basis.get_rotation_quaternion())
