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

var _ik: ArmIK


func _ready() -> void:
	var sk := get_skeleton()
	if sk:
		_ik = ArmIK.new(sk)


func _process_modification() -> void:
	var sk := get_skeleton()
	if _ik == null or not _ik.ok:
		return
	var _b := _ik.b
	var _up := _ik.up
	var _fwd := _ik.fwd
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
	_ik.solve(sk, "Right", tr, right * 1.0 - _up * 0.9, _ik.hand_basis(sk, true, dir, gb.y, left))
	_ik.solve(sk, "Left", tl, -_up * 1.0 + left * 0.35 - cf * 0.2, _ik.hand_basis(sk, false, dir, gb.y, left))
