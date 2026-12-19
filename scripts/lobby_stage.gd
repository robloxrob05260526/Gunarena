extends Node3D
class_name LobbyStage
## The lobby backdrop, as in Gray-arena: the operator standing on a hexagon
## pad in a dim hangar, lit from the front with a cool rim light. Drag to turn
## the operator around.

var operator: Node3D
var cam: Camera3D
var _yaw := 0.0
var _yaw_target := 0.0


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("11181a")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("5d7378")
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color("1a2427")
	e.fog_density = 0.02
	env.environment = e
	add_child(env)
	# floor, back wall, side pillars and a few crates in the dark
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor.mesh = pm
	var fm := Assets.material("concrete").duplicate() as StandardMaterial3D
	fm.albedo_color = Color(0.45, 0.5, 0.5)
	fm.uv1_scale = Vector3(10, 10, 1)
	floor.material_override = fm
	add_child(floor)
	var wall_m := Assets.material("wall").duplicate() as StandardMaterial3D
	wall_m.albedo_color = Color(0.4, 0.45, 0.46)
	wall_m.uv1_scale = Vector3(6, 2, 1)
	_box(Vector3(0, 4, -6.5), Vector3(24, 8, 0.4), wall_m)
	var metal := Assets.material("metal")
	for x in [-3.6, 3.6]:
		_box(Vector3(x, 3.5, -5.6), Vector3(0.22, 7, 0.22), metal)
	for p in [[Vector3(5.5, 0, -3.5), 0.3], [Vector3(6.4, 0, -1.2), -0.2], [Vector3(-6.0, 0, -3.0), 0.5]]:
		var c := Assets.model("crate")
		if c:
			add_child(c)
			c.position = p[0]
			c.rotation.y = p[1]
			c.scale = Vector3.ONE * 1.6
	_hexagon()
	operator = Assets.model("op_egret")
	if operator:
		add_child(operator)
		operator.rotation.y = 0.0
		var lib := Enemy.animation_library()
		if lib:
			var ap := AnimationPlayer.new()
			operator.add_child(ap)
			ap.add_animation_library("", lib)
			for n in ap.get_animation_list():
				if String(n) == "Idle" or String(n) == "Idle_Loop":
					ap.play(n)
					break
	var key := SpotLight3D.new()
	key.position = Vector3(1.2, 4.5, 3.2)
	key.light_color = Color(1.0, 0.95, 0.88)
	key.light_energy = 6.0
	key.spot_range = 12.0
	key.spot_angle = 30.0
	key.shadow_enabled = true
	add_child(key)
	key.look_at(Vector3(0, 1.0, 0))
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.8, 2.4, -1.6)
	rim.light_color = Color(0.45, 0.75, 0.9)
	rim.light_energy = 2.2
	rim.omni_range = 5.0
	add_child(rim)
	var fill := OmniLight3D.new()
	fill.position = Vector3(2.5, 1.5, 2.0)
	fill.light_color = Color(0.9, 0.7, 0.5)
	fill.light_energy = 0.6
	fill.omni_range = 6.0
	add_child(fill)
	cam = Camera3D.new()
	cam.fov = 38.0
	cam.current = true
	add_child(cam)
	cam.position = Vector3(0, 1.15, 4.3)
	cam.look_at(Vector3(0, 0.95, 0))


func _box(pos: Vector3, size: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	add_child(mi)


## Thin glowing outline of a hexagon pad under the operator.
func _hexagon() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.4, 0.38)
	m.emission_enabled = true
	m.emission = Color(0.35, 0.5, 0.45)
	m.emission_energy_multiplier = 0.2
	var r := 1.45
	for i in 6:
		var a0 := TAU * i / 6.0 + PI / 6.0
		var a1 := TAU * (i + 1) / 6.0 + PI / 6.0
		var p0 := Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := Vector3(cos(a1), 0, sin(a1)) * r
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(p0.distance_to(p1), 0.02, 0.05)
		mi.mesh = bm
		mi.material_override = m
		add_child(mi)
		mi.position = (p0 + p1) * 0.5 + Vector3(0, 0.012, 0)
		mi.rotation.y = -atan2(p1.z - p0.z, p1.x - p0.x)
	var pad := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.02
	cm.radial_segments = 6
	pad.mesh = cm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.13, 0.16, 0.16)
	pmat.roughness = 0.6
	pad.material_override = pmat
	pad.rotation.y = PI / 6.0
	pad.position.y = 0.006
	add_child(pad)


func turn(dx: float) -> void:
	_yaw_target += dx * 0.008


func _process(delta: float) -> void:
	_yaw = lerpf(_yaw, _yaw_target, minf(1.0, delta * 10.0))
	if operator:
		operator.rotation.y = PI + _yaw
