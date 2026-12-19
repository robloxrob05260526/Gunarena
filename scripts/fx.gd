extends Node3D
class_name Fx
## Pooled combat effects: tracers, impacts, blood, decals, explosions.

const FX_TEX := "res://assets/textures/fx/"
const MAX_DECALS := 60
const MAX_TRACERS := 24

var _tracers: Array[MeshInstance3D] = []
var _tracer_life: Array[float] = []
var _tracer_i := 0
var _decals: Array[Decal] = []
var _decal_i := 0
var _bursts := {}
var _hole_tex: Texture2D


static func get_fx(n: Node) -> Fx:
	return n.get_tree().get_first_node_in_group("fx") as Fx


func _ready() -> void:
	add_to_group("fx")
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.albedo_color = Color(1.0, 0.85, 0.5)
	tm.emission_enabled = true
	tm.emission = Color(1.0, 0.8, 0.45)
	tm.emission_energy_multiplier = 3.0
	var bm := BoxMesh.new()
	bm.size = Vector3(0.015, 0.015, 1.0)
	for i in MAX_TRACERS:
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = tm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_tracers.append(mi)
		_tracer_life.append(0.0)
	if ResourceLoader.exists(FX_TEX + "bullet_hole.png"):
		_hole_tex = load(FX_TEX + "bullet_hole.png")
	_bursts["dust"] = _make_burst(Color(0.6, 0.57, 0.5), 10, 2.5, 0.35, 0.05)
	_bursts["spark"] = _make_burst(Color(1.0, 0.7, 0.3), 8, 6.0, 0.18, 0.02, true)
	_bursts["blood"] = _make_burst(Color(0.45, 0.02, 0.02), 12, 2.0, 0.3, 0.04)
	_bursts["debris"] = _make_burst(Color(0.3, 0.28, 0.25), 40, 12.0, 1.2, 0.1)
	_bursts["fire"] = _make_burst(Color(1.0, 0.55, 0.15), 30, 6.0, 0.5, 0.35, true)
	_bursts["smoke"] = _make_burst(Color(0.25, 0.24, 0.23, 0.6), 24, 2.0, 2.5, 0.8)


func _make_burst(color: Color, amount: int, speed: float, life: float, size: float, glow := false) -> Array:
	var pool := []
	for i in 6:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.amount = amount
		p.lifetime = life
		p.explosiveness = 0.95
		p.direction = Vector3(0, 1, 0)
		p.spread = 50.0
		p.initial_velocity_min = speed * 0.4
		p.initial_velocity_max = speed
		p.gravity = Vector3(0, -9.8, 0) if size < 0.3 else Vector3(0, 0.6, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.4
		var mesh := QuadMesh.new()
		mesh.size = Vector2(size, size)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		if glow:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var smoke_path := FX_TEX + "smoke.png"
		if size >= 0.3 and ResourceLoader.exists(smoke_path):
			m.albedo_texture = load(smoke_path)
		mesh.material = m
		p.mesh = mesh
		var g := Gradient.new()
		g.set_color(0, color)
		g.set_color(1, Color(color.r, color.g, color.b, 0.0))
		p.color_ramp = g
		add_child(p)
		pool.append(p)
	return [pool, 0]


func burst(kind: String, pos: Vector3, normal := Vector3.UP) -> void:
	if normal.length() < 0.5:
		normal = Vector3.UP
	normal = normal.normalized()
	var b: Array = _bursts[kind]
	var p: CPUParticles3D = b[0][b[1]]
	b[1] = (b[1] + 1) % b[0].size()
	p.global_position = pos
	if normal.cross(Vector3.UP).length() > 0.01:
		p.global_basis = Basis(normal.cross(Vector3.UP).normalized(), normal, normal.cross(normal.cross(Vector3.UP)).normalized()).orthonormalized()
	else:
		p.global_basis = Basis()
	p.restart()
	p.emitting = true


func tracer(from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) < 2.0 or not from.is_finite() or not to.is_finite():
		return
	var mi := _tracers[_tracer_i]
	_tracer_life[_tracer_i] = 0.05
	_tracer_i = (_tracer_i + 1) % MAX_TRACERS
	var mid := from.lerp(to, 0.5)
	var len := from.distance_to(to)
	mi.global_position = mid
	mi.look_at_from_position(mid, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	mi.scale = Vector3(1, 1, len * 0.6)
	mi.visible = true


func impact(pos: Vector3, normal: Vector3, collider: Object) -> void:
	var metal := false
	if collider is Node and (collider as Node).get_child_count() > 0:
		var mi = (collider as Node).get_child(0)
		if mi is MeshInstance3D and mi.material_override is StandardMaterial3D:
			metal = (mi.material_override as StandardMaterial3D).metallic > 0.3
	burst("spark" if metal else "dust", pos + normal * 0.02, normal)
	Sfx.play_at("impact_metal" if metal else "impact_concrete", pos, -6.0, 1.0, 40.0)
	_decal(pos, normal)


func blood(pos: Vector3, normal: Vector3) -> void:
	burst("blood", pos, normal)
	Sfx.play_at("impact_flesh", pos, -4.0, 1.0, 30.0)


func _decal(pos: Vector3, normal: Vector3) -> void:
	if _hole_tex == null or normal.length() < 0.5:
		return
	var d: Decal
	if _decals.size() < MAX_DECALS:
		d = Decal.new()
		d.texture_albedo = _hole_tex
		d.size = Vector3(0.12, 0.08, 0.12)
		d.cull_mask = 1
		add_child(d)
		_decals.append(d)
	else:
		d = _decals[_decal_i]
		_decal_i = (_decal_i + 1) % MAX_DECALS
	d.global_position = pos
	var up := normal.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	d.global_basis = Basis(side, up, side.cross(up)).rotated(up, randf() * TAU)


func explosion(pos: Vector3) -> void:
	burst("fire", pos + Vector3(0, 0.3, 0))
	burst("smoke", pos + Vector3(0, 0.5, 0))
	burst("debris", pos + Vector3(0, 0.2, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.light_energy = 8.0
	l.omni_range = 14.0
	add_child(l)
	l.global_position = pos + Vector3(0, 1, 0)
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, 0.5)
	t.tween_callback(l.queue_free)
	Sfx.play_at("explosion", pos, 4.0, 1.0, 200.0)


func _process(delta: float) -> void:
	for i in MAX_TRACERS:
		if _tracer_life[i] > 0.0:
			_tracer_life[i] -= delta
			if _tracer_life[i] <= 0.0:
				_tracers[i].visible = false
