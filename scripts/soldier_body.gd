class_name SoldierBody
extends RefCounted
## A realistic soldier (Microsoft Rocketbox, MIT) with a rifle in his hands.
## Used for AI enemies and the lobby operator.
##
## The clips are Gray-arena's rifle set baked onto each model's own skeleton
## (tools/import/bake_ga_anims.gd -> assets/anim/rbXX_rifle.res): idle, walk,
## jog, sprint, crouch, crouch_walk, air, death. The arms are not animated by
## the clips: RifleRig puts the hands on the gun every frame.

const VARIANTS := ["01", "03", "04"]

var root: Node3D        ## the model instance (faces +Z)
var skeleton: Skeleton3D
var anim: AnimationPlayer
var rig: RifleRig
var gun: Node3D         ## top-level gun model, placed by the rig

static var _libs := {}


## variant: "01", "03", "04" or "" for a random one. gun_key: Assets model name.
static func build(variant := "", gun_key := "tp_ak") -> SoldierBody:
	if variant == "":
		variant = VARIANTS[randi() % VARIANTS.size()]
	var inst := Assets.model("soldier_" + variant)
	if inst == null:
		return null
	var b := SoldierBody.new()
	b.root = inst
	b.skeleton = inst.find_child("GeneralSkeleton", true, false)
	if not _libs.has(variant):
		_libs[variant] = load("res://assets/anim/rb%s_rifle.res" % variant)
	var lib: AnimationLibrary = _libs[variant]
	if b.skeleton == null or lib == null:
		inst.queue_free()
		return null
	b.anim = AnimationPlayer.new()
	inst.add_child(b.anim)
	b.anim.add_animation_library("", lib)
	b.anim.playback_default_blend_time = 0.2
	b.rig = RifleRig.new()
	b.skeleton.add_child(b.rig)
	if gun_key != "":
		b.gun = Assets.model(gun_key)
		if b.gun:
			inst.add_child(b.gun)
			b.gun.top_level = true
			b.rig.gun = b.gun
	return b
