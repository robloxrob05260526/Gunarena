extends Node3D
class_name Level
## The harbour map. Builds collision, navigation, lighting and spawn data.
## Props use real models from Assets when present and grey boxes otherwise.

signal ready_to_play

const HALF := 60.0  # map is 120 x 120 m

var sky_yaw := 160.0
var nav_region: NavigationRegion3D
var geo: Node3D
var env: Environment
var sun: DirectionalLight3D
var detail: LevelDetail

var player_spawn := Transform3D(Basis(), Vector3(0, 0.1, 52))
var loot_spots: Array = []         # [position, kind]
var extract_points: Array = [
	{"name": "直升機坪", "pos": Vector3(44, 0, -46), "open_at": 240.0},
	{"name": "碼頭快艇", "pos": Vector3(-55, 0, -30)},
	{"name": "東側貨運閘門", "pos": Vector3(52, 0, 42), "cost": 12000},
]
var enemy_posts: Array = []        # [{pos, count, radius}]
var reinforcement_points: Array[Vector3] = []


func build() -> void:
	detail = LevelDetail.new(self)
	nav_region = NavigationRegion3D.new()
	add_child(nav_region)
	geo = Node3D.new()
	geo.name = "Geometry"
	nav_region.add_child(geo)
	_lighting()
	_ground_and_bounds()
	_warehouse()
	_office()
	_container_yard()
	_guard_house()
	_maintenance_shed()
	_workshop()
	_cover_clusters()
	_plaza_and_parking()
	_extraction_pads()
	_decor()
	detail.build()
	_gameplay_points()
	detail.merge_geometry()
	_bake_navigation()


# ------------------------------------------------------------------ helpers
func box(pos: Vector3, size: Vector3, mat: Material, rot_y := 0.0, collide := true, parent: Node3D = null) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	root.add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		root.add_child(cs)
	(parent if parent else geo).add_child(root)
	if collide and parent == null and pos.y - size.y * 0.5 < 0.1 and size.y > 0.4:
		detail.footprints.append([Vector3(pos.x, 0, pos.z), Vector2(size.x, size.z), rot_y])
	return root


## A real model at its natural size (times `scale`) standing on `pos`, with a
## box collider around it. Falls back to a textured box when the model is missing.
func prop(model_name: String, pos: Vector3, fallback_size: Vector3, fallback: Material, rot_y := 0.0, collide := true, scale := 1.0, tint := Color.WHITE) -> Node3D:
	var inst := Assets.model(model_name)
	if inst == null:
		return box(pos + Vector3(0, fallback_size.y * 0.5, 0), fallback_size, fallback, rot_y, collide)
	if tint != Color.WHITE:
		Assets.tint_model(inst, tint)
	var root: Node3D = StaticBody3D.new() if collide else Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	geo.add_child(root)
	root.add_child(inst)
	var aabb := Assets.model_aabb(model_name, inst)
	inst.scale = Vector3.ONE * scale
	var c := aabb.get_center() * scale
	inst.position = Vector3(-c.x, -aabb.position.y * scale, -c.z)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = aabb.size * scale
		cs.shape = sh
		cs.position.y = sh.size.y * 0.5
		root.add_child(cs)
		if pos.y < 0.1:
			detail.footprints.append([Vector3(pos.x, 0, pos.z), Vector2(sh.size.x, sh.size.z), rot_y])
	return root


## Straight axis-aligned wall from a to b with door/window openings.
## Each opening: [centre distance from a, width, bottom, top].
func wall(a: Vector3, b: Vector3, h: float, t: float, mat: Material, openings: Array = [], frames := true) -> void:
	var length := a.distance_to(b)
	var dir := (b - a).normalized()
	var rot := 0.0 if absf(dir.x) > 0.5 else PI * 0.5
	if a.y < 0.1:
		detail.walls.append([a, b, h, t])
	if frames:
		for o in openings:
			_opening_trim(a, dir, rot, t, o)
	var pieces: Array = []  # [start, end, y0, y1]
	var cursor := 0.0
	openings.sort_custom(func(p, q): return p[0] < q[0])
	for o in openings:
		var s: float = o[0] - o[1] * 0.5
		var e: float = o[0] + o[1] * 0.5
		if s > cursor:
			pieces.append([cursor, s, 0.0, h])
		if o[2] > 0.0:
			pieces.append([s, e, 0.0, o[2]])
		if o[3] < h:
			pieces.append([s, e, o[3], h])
		cursor = e
	if cursor < length:
		pieces.append([cursor, length, 0.0, h])
	for p in pieces:
		var l: float = p[1] - p[0]
		var hh: float = p[3] - p[2]
		if l < 0.01 or hh < 0.01:
			continue
		var mid: float = (p[0] + p[1]) * 0.5
		var pos := a + dir * mid + Vector3(0, p[2] + hh * 0.5, 0)
		box(pos, Vector3(l, hh, t), mat, rot)


static var _glass: StandardMaterial3D
static var _frame: StandardMaterial3D


## Window: steel frame, mullion, sill and a reflective pane. Door: jambs and lintel.
func _opening_trim(a: Vector3, dir: Vector3, rot: float, t: float, o: Array) -> void:
	if _glass == null:
		_glass = StandardMaterial3D.new()
		_glass.albedo_color = Color(0.1, 0.13, 0.15, 0.45)
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.metallic = 0.8
		_glass.roughness = 0.04
		_glass.metallic_specular = 1.0
		_frame = Assets.tinted("metal", Color(0.55, 0.57, 0.6)).duplicate()
	var c: float = o[0]
	var w: float = o[1]
	var y0: float = o[2]
	var y1: float = o[3]
	var hgt := y1 - y0
	var base := a + dir * c
	var f := 0.07
	var depth := t + 0.04
	if y0 > 0.0:
		var glass := MeshInstance3D.new()
		var qm := BoxMesh.new()
		qm.size = Vector3(w, hgt, 0.02)
		glass.mesh = qm
		glass.material_override = _glass
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass.position = base + Vector3(0, y0 + hgt * 0.5, 0)
		glass.rotation.y = rot
		geo.add_child(glass)
		box(base + Vector3(0, y0 - 0.04, 0), Vector3(w + 0.2, 0.08, depth + 0.1), _frame, rot, false)  # sill
		box(base + Vector3(0, y1 - f * 0.5, 0), Vector3(w, f, depth), _frame, rot, false)
		box(base + Vector3(0, y0 + f * 0.5, 0), Vector3(w, f, depth), _frame, rot, false)
		box(base + Vector3(0, y0 + hgt * 0.5, 0), Vector3(0.05, hgt, depth * 0.6), _frame, rot, false)  # mullion
	else:
		box(base + Vector3(0, y1 + 0.06, 0), Vector3(w + 0.24, 0.12, depth), _frame, rot, false)  # lintel
	for side in [-1.0, 1.0]:
		box(base + dir * side * (w * 0.5 - f * 0.5) + Vector3(0, y0 + hgt * 0.5, 0), Vector3(f, hgt, depth), _frame, rot, false)


## Walkable ramp from `low` (ground end) to `high`, `width` wide.
func ramp(low: Vector3, high: Vector3, width: float, mat: Material) -> void:
	var d := high - low
	var length := d.length()
	var body := StaticBody3D.new()
	geo.add_child(body)
	body.position = (low + high) * 0.5
	body.basis = Basis.looking_at(d.normalized(), Vector3.UP)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, 0.2, length)
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = bm.size
	cs.shape = sh
	body.add_child(cs)


# ------------------------------------------------------------------ build
func _lighting() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var sky_tex := Assets.sky_texture()
	if sky_tex:
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = sky_tex
		pm.energy_multiplier = 1.15
		sky.sky_material = pm
	else:
		var ps := ProceduralSkyMaterial.new()
		ps.sky_top_color = Color(0.32, 0.45, 0.62)
		ps.sky_horizon_color = Color(0.78, 0.74, 0.68)
		ps.ground_horizon_color = Color(0.6, 0.57, 0.52)
		ps.ground_bottom_color = Color(0.2, 0.19, 0.18)
		ps.sun_angle_max = 20.0
		sky.sky_material = ps
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.38
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.95
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.7, 0.66)
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.3
	env.fog_aerial_perspective = 0.4
	env.fog_sun_scatter = 0.25
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.1
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 120, 0)  # lines up with the sun in sky.jpg
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 2.9
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.2
	add_child(sun)
	Game.apply_graphics(env, sun)


func _ground_and_bounds() -> void:
	var asphalt := Assets.material("asphalt")
	var concrete := Assets.material("concrete")
	var wallm := Assets.material("wall")
	# ground slab
	box(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1.0, HALF * 2), asphalt)
	# concrete aprons around buildings (thin overlays so the ground reads as zones)
	box(Vector3(-32, 0.01, 0), Vector3(34, 0.02, 26), concrete, 0, false)
	box(Vector3(32, 0.01, 4), Vector3(22, 0.02, 18), concrete, 0, false)
	box(Vector3(0, 0.01, -36), Vector3(64, 0.02, 34), Assets.material("cracked"), 0, false)
	box(Vector3(-HALF + 6, 0.012, 0), Vector3(12, 0.02, HALF * 2), Assets.material("ground"), 0, false)
	# perimeter walls (west side is the quay)
	wall(Vector3(-HALF, 0, -HALF), Vector3(HALF, 0, -HALF), 4.0, 0.6, wallm)
	wall(Vector3(-HALF, 0, HALF), Vector3(HALF, 0, HALF), 4.0, 0.6, wallm)
	wall(Vector3(HALF, 0, -HALF), Vector3(HALF, 0, HALF), 4.0, 0.6, wallm)
	var pil := Assets.material("concrete")
	for i in 21:
		var k := -HALF + i * 6.0
		for pp in [Vector3(k, 2.1, -HALF), Vector3(k, 2.1, HALF), Vector3(HALF, 2.1, k)]:
			box(pp, Vector3(0.9, 4.2, 0.9), pil, 0, false)
	box(Vector3(0, 4.05, -HALF), Vector3(HALF * 2, 0.15, 0.8), pil, 0, false)
	box(Vector3(0, 4.05, HALF), Vector3(HALF * 2, 0.15, 0.8), pil, 0, false)
	box(Vector3(HALF, 4.05, 0), Vector3(0.8, 0.15, HALF * 2), pil, 0, false)
	# quay edge: low curb, life buoys and an invisible wall
	box(Vector3(-HALF + 0.3, 0.2, 0), Vector3(0.6, 0.4, HALF * 2), concrete)
	for z in [-40.0, -12.0, 18.0, 44.0]:
		prop("lifebuoy", Vector3(-HALF + 1.2, 0, z), Vector3(0.7, 0.7, 0.1), Assets.material("rust"), PI * 0.5, false)
	for p in [Vector3(-HALF - 14, -1.6, -20), Vector3(-HALF - 22, -1.6, 25)]:
		prop("buoy", p, Vector3(1, 2, 1), Assets.material("rust"), 0.0, false)
	var inv := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1, 12, HALF * 2)
	cs.shape = sh
	inv.position = Vector3(-HALF - 0.5, 6, 0)
	inv.add_child(cs)
	geo.add_child(inv)
	# sea
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	water.mesh = pm
	water.material_override = Assets.material("water")
	water.position = Vector3(-HALF - 200, -1.6, 0)
	add_child(water)
	box(Vector3(-HALF - 0.5, -1.0, 0), Vector3(1.0, 2.0, HALF * 2), concrete, 0, false)


func _warehouse() -> void:
	var w := Assets.material("roof")
	var roof := Assets.material("rusty_roof")
	var metal := Assets.material("metal")
	var x0 := -46.0
	var x1 := -18.0
	var z0 := -10.0
	var z1 := 10.0
	var h := 9.0
	wall(Vector3(x0, 0, z0), Vector3(x1, 0, z0), h, 0.4, w, [[6.0, 2.0, 1.2, 2.4], [22.0, 2.0, 1.2, 2.4]])
	wall(Vector3(x0, 0, z1), Vector3(x1, 0, z1), h, 0.4, w, [[14.0, 4.5, 0.0, 4.5], [5.0, 2.0, 1.2, 2.4], [23.0, 2.0, 1.2, 2.4]])
	wall(Vector3(x1, 0, z0), Vector3(x1, 0, z1), h, 0.4, w, [[10.0, 5.0, 0.0, 4.8]])
	wall(Vector3(x0, 0, z0), Vector3(x0, 0, z1), h, 0.4, w, [[14.0, 2.4, 0.0, 2.8]])
	box(Vector3((x0 + x1) * 0.5, h + 0.15, 0), Vector3(x1 - x0 + 0.8, 0.3, z1 - z0 + 0.8), roof)
	# concrete plinth and steel corner columns break up the long walls
	var plinth := Assets.material("wall")
	var col := Assets.tinted("metal", Color(0.75, 0.55, 0.2))
	for seg in [[Vector3(x0, 0, z0), Vector3(x1, 0, z0)], [Vector3(x0, 0, z1 + 0.0), Vector3(x0 + 11.75, 0, z1)], [Vector3(x0 + 16.25, 0, z1), Vector3(x1, 0, z1)]]:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		box((a + b) * 0.5 + Vector3(0, 0.6, 0), Vector3(a.distance_to(b), 1.2, 0.55), plinth, 0, false)
	for cx in [x0, x0 + 7.0, x0 + 14.0, x0 + 21.0, x1]:
		for cz in [z0, z1]:
			box(Vector3(cx, h * 0.5, cz), Vector3(0.5, h, 0.6), col, 0, false)
	# mezzanine with railing and ramp
	box(Vector3(-36.5, 3.4, -7.5), Vector3(17, 0.3, 4.6), metal)
	for x in range(-44, -28, 2):
		box(Vector3(x + 0.5, 4.05, -5.25), Vector3(2.0, 1.0, 0.08), metal)
	ramp(Vector3(-19.5, 0.0, -7.5), Vector3(-28.0, 3.55, -7.5), 3.0, metal)
	# rows of stacked crates give cover lanes
	for row in [[-38.0, -1.0], [-38.0, 4.5], [-26.0, 4.5]]:
		for i in 4:
			var x: float = row[0] - 3.3 + i * 2.2
			crate_stack(Vector3(x, 0, row[1]), 2 if i % 2 == 0 else 1)
	for p in [Vector3(-24, 0, -1.5), Vector3(-29, 0, 0.5), Vector3(-43, 0, 7.5), Vector3(-21, 0, 7.8)]:
		prop("tote", p, Vector3(1.2, 1.2, 1.2), Assets.material("wood"), randf() * 0.3)
	for p in [Vector3(-45, 0, -2), Vector3(-45, 0, 3), Vector3(-19, 0, 3)]:
		prop("propane", p, Vector3(0.4, 1.2, 0.4), Assets.material("metal"))
	prop("generator", Vector3(-44.5, 0, -7.5), Vector3(1, 0.8, 0.6), metal, PI * 0.5)
	prop("power_box", Vector3(-45.6, 0, 1.0), Vector3(0.8, 1.6, 0.4), metal, PI * 0.5, false)
	for x in [-43.0, -40.6]:
		prop("shelf", Vector3(x, 0, 9.1), Vector3(2, 2, 0.6), metal)
	prop("extinguisher", Vector3(-18.6, 0, -9.4), Vector3(0.3, 0.6, 0.3), metal, -PI * 0.5, false)
	prop("hand_truck", Vector3(-22, 0, -4), Vector3(0.6, 1.2, 0.6), metal, 0.6)
	for x in [-40.0, -32.0, -24.0]:
		var lamp := Assets.model("hang_lamp")
		if lamp:
			lamp.position = Vector3(x, h - Assets.aabb_of(lamp).end.y, 0)
			geo.add_child(lamp)
	_lamp(Vector3(-38, 7.5, 0))
	_lamp(Vector3(-26, 7.5, 0))
	_probe(Vector3((x0 + x1) * 0.5, h * 0.5, 0), Vector3(x1 - x0, h, z1 - z0))
	# roller shutters half open above the big doors
	var sh := Assets.material("shutter")
	box(Vector3(x0 + 14.0, 4.5 + 0.9, z1 + 0.05), Vector3(4.5, 1.8, 0.08), sh, 0, false)
	box(Vector3(x1 + 0.05, 4.8 + 0.8, 0), Vector3(5.0, 1.6, 0.08), sh, PI * 0.5, false)


func _office() -> void:
	var w := Assets.tinted("plaster", Color(0.92, 0.9, 0.86))
	var c := Assets.material("concrete")
	var x0 := 24.0
	var x1 := 40.0
	var z0 := -2.0
	var z1 := 10.0
	var fh := 3.5
	# ground floor
	wall(Vector3(x0, 0, z0), Vector3(x1, 0, z0), fh, 0.3, w, [[4.0, 1.6, 1.0, 2.2], [11.0, 1.6, 1.0, 2.2]])
	wall(Vector3(x0, 0, z1), Vector3(x1, 0, z1), fh, 0.3, w, [[8.0, 2.4, 0.0, 2.6], [3.0, 1.6, 1.0, 2.2], [13.0, 1.6, 1.0, 2.2]])
	wall(Vector3(x0, 0, z0), Vector3(x0, 0, z1), fh, 0.3, w, [[6.0, 2.4, 0.0, 2.6]])
	wall(Vector3(x1, 0, z0), Vector3(x1, 0, z1), fh, 0.3, w, [[6.0, 1.6, 1.0, 2.2]])
	wall(Vector3(32, 0, z0), Vector3(32, 0, z1), fh, 0.2, w, [[3.0, 1.2, 0.0, 2.4], [9.0, 1.2, 0.0, 2.4]])
	box(Vector3(32, fh, 4), Vector3(x1 - x0 + 0.3, 0.3, z1 - z0 + 0.3), c)
	# upper floor
	wall(Vector3(x0, fh, z0), Vector3(x1, fh, z0), fh, 0.3, w, [[13.0, 1.4, 0.0, 2.4], [5.0, 2.0, 1.0, 2.2]])
	wall(Vector3(x0, fh, z1), Vector3(x1, fh, z1), fh, 0.3, w, [[4.0, 2.0, 1.0, 2.2], [12.0, 2.0, 1.0, 2.2]])
	wall(Vector3(x0, fh, z0), Vector3(x0, fh, z1), fh, 0.3, w, [[6.0, 2.0, 1.0, 2.2]])
	wall(Vector3(x1, fh, z0), Vector3(x1, fh, z1), fh, 0.3, w, [[6.0, 2.0, 1.0, 2.2]])
	box(Vector3(32, fh * 2, 4), Vector3(x1 - x0 + 0.3, 0.3, z1 - z0 + 0.3), c)
	# exterior ramp along the north side up to the upper door
	ramp(Vector3(26.0, 0.0, -3.6), Vector3(36.0, fh + 0.15, -3.6), 2.6, c)
	box(Vector3(37.6, fh, -3.6), Vector3(3.2, 0.3, 2.6), c)
	for p in [Vector3(27, 0, 2), Vector3(35, 0, 8), Vector3(28, fh + 0.15, 8)]:
		crate_stack(p, 1)
	_facade(x0, x1, z0, z1, fh)
	prop("file_cabinet", Vector3(30, 0, 9.4), Vector3(0.6, 1.3, 0.6), Assets.material("metal"))
	prop("utility_box", Vector3(40.4, 0, 2), Vector3(0.8, 1.6, 0.4), Assets.material("metal"), -PI * 0.5)
	prop("utility_box_2", Vector3(23.6, 0, 1), Vector3(0.8, 1.6, 0.4), Assets.material("metal"), PI * 0.5)
	for p in [Vector3(40.5, 1.0, 6.5), Vector3(40.5, 4.5, 1.0)]:
		var ac := prop("aircon", p, Vector3(0.9, 0.7, 0.4), Assets.material("metal"), -PI * 0.5, false)
		ac.position.y = p.y
	for p in [Vector3(25, 0, 11), Vector3(38, 0, 11)]:
		prop("trash", p, Vector3(0.7, 1.0, 0.7), Assets.material("metal"))
	_lamp(Vector3(28, 3.1, 4))
	_lamp(Vector3(36, 6.6, 4))
	_probe(Vector3(32, fh * 0.5, 4), Vector3(x1 - x0, fh, z1 - z0))
	_probe(Vector3(32, fh * 1.5, 4), Vector3(x1 - x0, fh, z1 - z0))


## Office exterior detail: brick plinth, floor band, parapet, roof units, canopy.
func _facade(x0: float, x1: float, z0: float, z1: float, fh: float) -> void:
	var brick := Assets.material("red_brick")
	var band := Assets.material("wall")
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var wx := x1 - x0
	var wz := z1 - z0
	for side in [[Vector3(cx, 0, z0 - 0.2), Vector3(wx + 0.5, 0, 0.12)], [Vector3(cx, 0, z1 + 0.2), Vector3(wx + 0.5, 0, 0.12)],
			[Vector3(x0 - 0.2, 0, cz), Vector3(0.12, 0, wz + 0.5)], [Vector3(x1 + 0.2, 0, cz), Vector3(0.12, 0, wz + 0.5)]]:
		var p: Vector3 = side[0]
		var sz: Vector3 = side[1]
		box(p + Vector3(0, 0.45, 0), Vector3(sz.x, 0.9, sz.z), brick, 0, false)            # plinth (below windows)
		box(p + Vector3(0, fh + 0.15, 0), Vector3(sz.x, 0.35, sz.z + 0.06), band, 0, false)  # floor band
		box(p + Vector3(0, fh * 2 + 0.45, 0), Vector3(sz.x, 0.9, sz.z + 0.1), band, 0, false)  # parapet
	for p in [Vector3(28, fh * 2 + 0.15, 7), Vector3(35, fh * 2 + 0.15, 1.5)]:
		var ac := prop("aircon", p, Vector3(0.9, 0.7, 0.4), Assets.material("metal"), 0.0, false)
		ac.position.y = p.y
	# entrance canopy over the south door
	box(Vector3(x0 + 8.0, 2.95, z1 + 0.9), Vector3(3.4, 0.14, 1.8), Assets.tinted("metal", Color(0.45, 0.47, 0.5)), 0, false)


## Open-fronted maintenance shed in the south-west, rusty corrugated iron.
func _maintenance_shed() -> void:
	var w := Assets.material("rusty_roof")
	var x0 := -52.0
	var x1 := -36.0
	var z0 := 34.0
	var z1 := 46.0
	var h := 6.0
	wall(Vector3(x0, 0, z0), Vector3(x1, 0, z0), h, 0.3, w, [[5.0, 5.0, 0.0, 4.5], [12.5, 1.6, 1.4, 2.6]])
	wall(Vector3(x0, 0, z1), Vector3(x1, 0, z1), h, 0.3, w, [[8.0, 1.6, 1.4, 2.6]])
	wall(Vector3(x0, 0, z0), Vector3(x0, 0, z1), h, 0.3, w, [[6.0, 1.2, 0.0, 2.3]])
	wall(Vector3(x1, 0, z0), Vector3(x1, 0, z1), h, 0.3, w, [[4.0, 4.0, 0.0, 4.0]])
	box(Vector3((x0 + x1) * 0.5, h + 0.12, (z0 + z1) * 0.5), Vector3(x1 - x0 + 1.0, 0.25, z1 - z0 + 1.0), Assets.material("roof"))
	box(Vector3((x0 + x1) * 0.5, 0.01, (z0 + z1) * 0.5), Vector3(x1 - x0, 0.02, z1 - z0), Assets.material("concrete"), 0, false)
	var col := Assets.tinted("shutter", Color(0.5, 0.52, 0.55))
	for cx in [x0, -44.0, x1]:
		for cz in [z0, z1]:
			box(Vector3(cx, h * 0.5, cz), Vector3(0.4, h, 0.4), col, 0, false)
	# a truck in for repair, workbench shelves, drums
	prop("truck", Vector3(-44.5, 0, 40.5), Vector3(2.4, 2.8, 7), Assets.material("metal"), PI * 0.5 + 0.08)
	for x in [-50.5, -48.3]:
		prop("shelf", Vector3(x, 0, 45.3), Vector3(2, 2, 0.6), Assets.material("metal"))
	prop("generator", Vector3(-38.0, 0, 44.5), Vector3(1, 0.8, 0.6), Assets.material("metal"), 0.3)
	prop("barrel", Vector3(-51, 0, 35.5), Vector3(0.6, 0.9, 0.6), Assets.material("rust"))
	prop("barrel", Vector3(-50.2, 0, 35.8), Vector3(0.6, 0.9, 0.6), Assets.material("rust"))
	prop("tyre", Vector3(-37.5, 0, 36.5), Vector3(0.7, 0.3, 0.7), Assets.material("metal"), 0.4, false)
	_lamp(Vector3(-44, h - 0.6, 40))
	_probe(Vector3((x0 + x1) * 0.5, h * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, h, z1 - z0))


## Two-storey brick workshop east of the office, with an outside stair ramp.
func _workshop() -> void:
	var w := Assets.material("brick")
	var c := Assets.material("concrete")
	var x0 := 44.0
	var x1 := 56.0
	var z0 := 8.0
	var z1 := 22.0
	var fh := 3.6
	wall(Vector3(x0, 0, z0), Vector3(x1, 0, z0), fh, 0.3, w, [[3.0, 1.4, 1.0, 2.3], [8.5, 1.4, 1.0, 2.3]])
	wall(Vector3(x0, 0, z1), Vector3(x1, 0, z1), fh, 0.3, w, [[4.0, 2.4, 0.0, 2.6], [9.5, 1.4, 1.0, 2.3]])
	wall(Vector3(x0, 0, z0), Vector3(x0, 0, z1), fh, 0.3, w, [[4.0, 1.4, 0.0, 2.3], [10.0, 1.4, 1.0, 2.3]])
	wall(Vector3(x1, 0, z0), Vector3(x1, 0, z1), fh, 0.3, w, [[7.0, 1.4, 1.0, 2.3]])
	wall(Vector3(x0, 0, 15.0), Vector3(x1, 0, 15.0), fh, 0.2, Assets.material("plaster"), [[3.0, 1.2, 0.0, 2.3], [9.0, 1.2, 0.0, 2.3]])
	box(Vector3(50, fh, 15), Vector3(x1 - x0 + 0.3, 0.3, z1 - z0 + 0.3), c)
	wall(Vector3(x0, fh, z0), Vector3(x1, fh, z0), fh, 0.3, w, [[3.0, 1.4, 1.0, 2.3], [8.5, 1.4, 1.0, 2.3]])
	wall(Vector3(x0, fh, z1), Vector3(x1, fh, z1), fh, 0.3, w, [[4.0, 1.4, 1.0, 2.3], [9.5, 1.4, 1.0, 2.3]])
	wall(Vector3(x0, fh, z0), Vector3(x0, fh, z1), fh, 0.3, w, [[3.0, 1.2, 0.0, 2.3], [10.0, 1.4, 1.0, 2.3]])
	wall(Vector3(x1, fh, z0), Vector3(x1, fh, z1), fh, 0.3, w, [[7.0, 1.4, 1.0, 2.3]])
	box(Vector3(50, fh * 2, 15), Vector3(x1 - x0 + 0.3, 0.3, z1 - z0 + 0.3), c)
	for side in [[Vector3(50, 0, z0 - 0.2), Vector3(x1 - x0 + 0.5, 0, 0.12)], [Vector3(50, 0, z1 + 0.2), Vector3(x1 - x0 + 0.5, 0, 0.12)],
			[Vector3(x0 - 0.2, 0, 15), Vector3(0.12, 0, z1 - z0 + 0.5)], [Vector3(x1 + 0.2, 0, 15), Vector3(0.12, 0, z1 - z0 + 0.5)]]:
		var p: Vector3 = side[0]
		var sz: Vector3 = side[1]
		box(p + Vector3(0, fh + 0.15, 0), Vector3(sz.x, 0.3, sz.z + 0.06), c, 0, false)
		box(p + Vector3(0, fh * 2 + 0.4, 0), Vector3(sz.x, 0.8, sz.z + 0.1), c, 0, false)
	# exterior ramp up the west side to the upper door
	ramp(Vector3(42.6, 0.0, 20.5), Vector3(42.6, fh + 0.15, 12.0), 2.2, c)
	box(Vector3(42.6, fh, 10.9), Vector3(2.2, 0.3, 2.2), c)
	prop("aircon", Vector3(50, fh * 2 + 0.15, 11), Vector3(0.9, 0.7, 0.4), Assets.material("metal"), 0.0, false).position.y = fh * 2 + 0.15
	prop("hand_truck", Vector3(46, 0, 20), Vector3(0.6, 1.2, 0.6), Assets.material("metal"), 0.4)
	crate_stack(Vector3(54.5, 0, 9.5), 2)
	prop("shelf", Vector3(55.2, fh + 0.15, 18), Vector3(2, 2, 0.6), Assets.material("metal"), PI * 0.5)
	_lamp(Vector3(50, 3.0, 11.5))
	_lamp(Vector3(50, fh + 3.0, 15))
	_probe(Vector3(50, fh * 0.5, 15), Vector3(x1 - x0, fh, z1 - z0))
	_probe(Vector3(50, fh * 1.5, 15), Vector3(x1 - x0, fh, z1 - z0))


## Containers, low walls and wrecks spread over the open ground so every
## crossing has cover within a few metres.
func _cover_clusters() -> void:
	var colors := [Color(1.0, 0.62, 0.55), Color(0.62, 0.78, 1.0), Color(0.7, 0.95, 0.72), Color(1.0, 0.92, 0.6), Color(1, 1, 1)]
	var size := Vector3(6.1, 2.6, 2.44)
	# [position, rotation, stacked]
	var cont := [
		[Vector3(-22, 0, 31), PI * 0.5, true], [Vector3(-22, 0, 34), PI * 0.5, false],
		[Vector3(27, 0, 22), 0.0, true], [Vector3(-2, 0, 38), 0.3, false],
		[Vector3(48, 0, 40), PI * 0.5, true], [Vector3(48, 0, 43), PI * 0.5, false],
		[Vector3(-53, 0, -6), 0.0, false], [Vector3(36, 0, -28), 0.15, true],
		[Vector3(-34, 0, -26), PI * 0.5, false], [Vector3(10, 0, -4), PI * 0.5, false],
	]
	for i in cont.size():
		var c: Array = cont[i]
		var col: Color = colors[i % colors.size()]
		var rot: float = c[1]
		prop("container", c[0], size, Assets.tinted("container", col), rot + PI * 0.5, true, 1.0, col)
		if c[2]:
			var col2: Color = colors[(i + 2) % colors.size()]
			prop("container", c[0] + Vector3(0, size.y, 0), size, Assets.tinted("container", col2), rot + PI * 0.5 + 0.03, true, 1.0, col2)
	# low concrete walls (waist high) with gaps
	var low := Assets.material("wall")
	for seg in [[Vector3(-8, 0, 42), 6.0, 0.0], [Vector3(18, 0, 30), 5.0, PI * 0.5], [Vector3(-36, 0, 16), 5.0, 0.0],
			[Vector3(36, 0, 16), 4.0, 0.0], [Vector3(-14, 0, -2), 4.0, 0.0], [Vector3(21, 0, -8), 5.0, PI * 0.5]]:
		var p: Vector3 = seg[0]
		box(p + Vector3(0, 0.6, 0), Vector3(seg[1], 1.2, 0.4), low, seg[2])
	# more wrecks and parked vehicles
	prop("van", Vector3(-22, 0, -16), Vector3(1.9, 2.0, 4.4), Assets.material("metal"), 1.4)
	prop("wreck_2", Vector3(16, 0, 4), Vector3(1.9, 1.5, 4.4), Assets.material("metal"), 0.6)
	prop("car", Vector3(-4, 0, 26), Vector3(1.9, 1.5, 4.4), Assets.material("metal"), -0.4)
	prop("burnt_1", Vector3(40, 0, 36), Vector3(1.9, 1.5, 4.4), Assets.material("metal"), 2.2)
	prop("truck", Vector3(-44, 0, -16), Vector3(2.4, 2.8, 7), Assets.material("metal"), 0.1)
	# extra street lights along the main road
	for p in [Vector3(-10, 0, 22), Vector3(10, 0, 22), Vector3(-26, 0, 14), Vector3(42, 0, -4), Vector3(-30, 0, 48)]:
		prop("street_lamp", p, Vector3(0.3, 7.0, 0.3), Assets.material("metal"), 0.0, true)


## Small brick guard house by the spawn road.
func _guard_house() -> void:
	var brick := Assets.material("red_brick")
	var x0 := 9.0
	var x1 := 15.0
	var z0 := 46.0
	var z1 := 51.0
	var h := 3.2
	wall(Vector3(x0, 0, z0), Vector3(x1, 0, z0), h, 0.25, brick, [[3.0, 1.8, 1.0, 2.2]])
	wall(Vector3(x0, 0, z1), Vector3(x1, 0, z1), h, 0.25, brick, [[1.6, 1.0, 0.0, 2.2], [4.2, 1.4, 1.0, 2.2]])
	wall(Vector3(x0, 0, z0), Vector3(x0, 0, z1), h, 0.25, brick, [[2.5, 1.4, 1.0, 2.2]])
	wall(Vector3(x1, 0, z0), Vector3(x1, 0, z1), h, 0.25, brick)
	box(Vector3((x0 + x1) * 0.5, h + 0.1, (z0 + z1) * 0.5), Vector3(x1 - x0 + 0.5, 0.2, z1 - z0 + 0.5), Assets.material("wall"))
	box(Vector3((x0 + x1) * 0.5, h + 0.45, z0 - 0.2), Vector3(x1 - x0 + 0.5, 0.5, 0.15), Assets.material("wall"), 0, false)
	box(Vector3((x0 + x1) * 0.5, h + 0.45, z1 + 0.2), Vector3(x1 - x0 + 0.5, 0.5, 0.15), Assets.material("wall"), 0, false)
	box(Vector3((x0 + x1) * 0.5, 0.01, z1 + 3.0), Vector3(10, 0.02, 6), Assets.material("pavers"), 0, false)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3((x0 + x1) * 0.5, 2.6, (z0 + z1) * 0.5)
	lamp.omni_range = 6.0
	lamp.light_energy = 0.8
	lamp.light_color = Color(1.0, 0.9, 0.75)
	add_child(lamp)
	_probe(Vector3((x0 + x1) * 0.5, h * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, h, z1 - z0))


## Interior reflection probe: indoor surfaces stop picking up the bright sky.
func _probe(center: Vector3, size: Vector3) -> void:
	var rp := ReflectionProbe.new()
	rp.position = center
	rp.size = size + Vector3(0.6, 0.6, 0.6)
	rp.interior = true
	rp.box_projection = true
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = Color(0.42, 0.42, 0.44)
	rp.ambient_color_energy = 0.55
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.max_distance = 40.0
	add_child(rp)


func _container_yard() -> void:
	var colors := [Color(1.0, 0.62, 0.55), Color(0.62, 0.78, 1.0), Color(0.7, 0.95, 0.72), Color(1.0, 0.92, 0.6), Color(1, 1, 1)]
	var size := Vector3(6.1, 2.6, 2.44)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var rows := [-48.0, -42.5, -30.5, -25.0]
	for z in rows:
		var x := -28.0
		while x < 30.0:
			if rng.randf() < 0.18:
				x += 7.0
				continue
			var stack := 1 + int(rng.randf() < 0.45)
			for s in stack:
				var col: Color = colors[rng.randi() % colors.size()]
				prop("container", Vector3(x, s * size.y, z), size, Assets.tinted("container", col), PI * 0.5 + (rng.randf() - 0.5) * 0.04, true, 1.0, col)
			x += 7.0
	# a column of containers turned 90 degrees to break up the lanes
	for z in [-36.0, -36.0 + 7.0]:
		for x in [-14.0, 16.0]:
			prop("container", Vector3(x, 0, z - 3.5), size, Assets.tinted("container", colors[1]), 0.0, true, 1.0, colors[1])
	# open container holding intel C
	var m2 := Assets.tinted("container", colors[3])
	box(Vector3(2.0, 1.3, -37.0), Vector3(6.1, 2.6, 0.1), m2)
	box(Vector3(2.0, 1.3, -34.6), Vector3(6.1, 2.6, 0.1), m2)
	box(Vector3(2.0, 2.6, -35.8), Vector3(6.1, 0.1, 2.44), m2)
	box(Vector3(5.0, 1.3, -35.8), Vector3(0.1, 2.6, 2.44), m2)


func _plaza_and_parking() -> void:
	var c := Assets.material("concrete")
	# jersey barriers and sandbags across the open middle
	var barriers := [Vector3(-8, 0, 20), Vector3(-3, 0, 22), Vector3(6, 0, 18), Vector3(12, 0, 24), Vector3(0, 0, 8), Vector3(-10, 0, 2), Vector3(9, 0, 0), Vector3(-2, 0, -10), Vector3(14, 0, -12)]
	var wallm := Assets.material("wall")
	for i in barriers.size():
		var rot := (i % 3 - 1) * 0.5
		var a := Basis(Vector3.UP, rot) * Vector3(1.05, 0, 0)
		for k in [-1, 1]:
			prop("barrier" if (i + k) % 3 != 0 else "barrier_2", barriers[i] + a * k, Vector3(2.0, 1.0, 0.6), wallm, rot + PI * 0.5)
	for p in [Vector3(-14, 0, 32), Vector3(14, 0, 34), Vector3(-6, 0, -16), Vector3(20, 0, -16)]:
		crate_stack(p, 3)
		crate_stack(p + Vector3(1.8, 0, 0.3), 2)
		prop("tote", p + Vector3(-1.8, 0, 0.2), Vector3(1.2, 1.2, 1.2), c)
	# parking with trucks near spawn
	var trucks := [Vector3(-22, 0, 44), Vector3(-16, 0, 44), Vector3(20, 0, 42), Vector3(30, 0, 30), Vector3(4, 0, 30), Vector3(-30, 0, 12), Vector3(46, 0, -20)]
	var kinds := ["truck", "van", "car", "wreck_1", "burnt_1", "wreck_2", "burnt_2"]
	for i in trucks.size():
		prop(kinds[i], trucks[i], Vector3(1.9, 1.5, 4.4), Assets.material("metal"), [0.0, 0.1, 0.0, PI * 0.5, 0.7, -0.3, 1.2][i])
		prop("jerrycan" if i % 2 == 0 else "jerrycan_green", trucks[i] + Vector3(1.4, 0, 1.5), Vector3(0.2, 0.45, 0.35), Assets.material("metal"), 0.4, false)
	for p in [Vector3(-40, 0, 30), Vector3(-37, 0, 31), Vector3(40, 0, 24), Vector3(42, 0, 26), Vector3(-6, 0, -20), Vector3(26, 0, -18)]:
		prop("barrel", p, Vector3(0.6, 0.9, 0.6), Assets.material("rust"))
		prop("lpg", p + Vector3(0.9, 0, 0.3), Vector3(0.4, 0.7, 0.4), Assets.material("metal"), 0.0, false)
		prop("tyre", p + Vector3(-0.8, 0, 0.6), Vector3(0.7, 0.3, 0.7), Assets.material("metal"), randf() * TAU, false)
	for p in [Vector3(-12, 0, 12), Vector3(12, 0, 10), Vector3(-25, 0, 22), Vector3(22, 0, 16), Vector3(-30, 0, -18), Vector3(30, 0, -14)]:
		crate_stack(p, 2)
		crate_stack(p + Vector3(1.6, 0, 0.2), 1)


func _extraction_pads() -> void:
	for x in extract_points:
		var pad := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 5.0
		cm.bottom_radius = 5.0
		cm.height = 0.04
		pad.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.75, 0.2, 0.22)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pad.material_override = m
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pad.position = x.pos + Vector3(0, 0.03, 0)
		geo.add_child(pad)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.25)
		l.omni_range = 7.0
		l.light_energy = 1.2
		l.position = x.pos + Vector3(0, 1.5, 0)
		add_child(l)


## A searchable container: real model plus a loot spot for the match.
func loot_crate(pos: Vector3, kind: String) -> void:
	var options := {"crate": ["weapon_crate", "ammo_crate", "weapon_case"], "toolbox": ["loot_toolbox", "loot_toolbox_2"], "safe": ["safe", "safe_heavy"]}
	var list: Array = options[kind]
	var model: String = list[int(absf(pos.x * 7.0 + pos.z * 3.0)) % list.size()]
	var size := {"crate": Vector3(1.0, 0.7, 0.6), "toolbox": Vector3(0.5, 0.3, 0.25), "safe": Vector3(0.8, 1.4, 0.5)}[kind] as Vector3
	if kind == "toolbox":
		crate_stack(pos, 1)
		var top := 0.0
		for c in geo.get_children():
			if c is StaticBody3D and (c as Node3D).position.distance_to(pos) < 0.3:
				for cc in c.get_children():
					if cc is CollisionShape3D:
						top = maxf(top, (cc.shape as BoxShape3D).size.y)
		prop(model, pos + Vector3(0, top if top > 0.0 else 0.75, 0), size, Assets.material("metal"), randf() * TAU, false)
	else:
		prop(model, pos, size, Assets.material("metal" if kind == "safe" else "wood"), randf_range(-0.3, 0.3))
	loot_spots.append([pos, kind])


func _decor() -> void:
	var metal := Assets.tinted("shutter", Color(1.1, 0.82, 0.32))
	_gantry_crane(metal)
	# fuel tanks in the north-west corner
	for p in [Vector3(-48, 0, -46), Vector3(-40, 0, -50)]:
		var inst := Assets.model("fuel_tank")
		if inst:
			prop("fuel_tank", p, Vector3(6, 8, 6), metal)
		else:
			var body := StaticBody3D.new()
			body.position = p + Vector3(0, 4, 0)
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 3.0
			cm.bottom_radius = 3.0
			cm.height = 8.0
			mi.mesh = cm
			mi.material_override = Assets.material("metal")
			body.add_child(mi)
			var cs := CollisionShape3D.new()
			var sh := CylinderShape3D.new()
			sh.radius = 3.0
			sh.height = 8.0
			cs.shape = sh
			body.add_child(cs)
			geo.add_child(body)
	# clutter along the perimeter walls: pallets of crates, drums, tyres, bags
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 26:
		var side := i % 3
		var k := rng.randf_range(-HALF + 6.0, HALF - 6.0)
		var p := [Vector3(k, 0, -HALF + 1.4), Vector3(k, 0, HALF - 1.4), Vector3(HALF - 1.4, 0, k)][side] as Vector3
		if p.distance_to(Vector3(0, 0, 52)) < 8.0 or (side == 1 and absf(p.x - 12.0) < 6.0):
			continue
		var pick := rng.randi() % 6
		match pick:
			0: crate_stack(p, 1 + rng.randi() % 2)
			1:
				prop("barrel", p, Vector3(0.6, 0.9, 0.6), Assets.material("rust"))
				prop("barrel", p + Vector3(0.7, 0, 0.2), Vector3(0.6, 0.9, 0.6), Assets.material("rust"))
			2:
				prop("tyre", p, Vector3(0.7, 0.3, 0.7), Assets.material("metal"), rng.randf() * TAU, false)
				prop("tyre", p + Vector3(0, 0.25, 0), Vector3(0.7, 0.3, 0.7), Assets.material("metal"), rng.randf() * TAU, false)
			3: prop("trashbag", p, Vector3(0.6, 0.5, 0.6), Assets.material("wood"), rng.randf() * TAU, false)
			4: prop("generator", p, Vector3(1, 0.8, 0.6), Assets.material("metal"), rng.randf() * TAU)
			5: prop("cement", p, Vector3(0.8, 0.3, 0.5), Assets.material("wood"), rng.randf() * TAU)
	# light poles
	for p in [Vector3(-10, 0, 40), Vector3(10, 0, 40), Vector3(-10, 0, -4), Vector3(18, 0, -4), Vector3(36, 0, -30)]:
		prop("street_lamp", p, Vector3(0.3, 7.0, 0.3), Assets.material("metal"), 0.0, true)
	for p in [Vector3(-14, 0, 36), Vector3(22, 0, 12), Vector3(-16, 0, -14)]:
		prop("hydrant", p, Vector3(0.4, 0.8, 0.4), Assets.material("metal"))
	for p in [Vector3(-48, 0, 26), Vector3(48, 0, 30), Vector3(8, 0, -16)]:
		prop("cement", p, Vector3(0.8, 0.3, 0.5), Assets.material("wood"), randf() * TAU)
		prop("trashbag", p + Vector3(1.0, 0, 0.4), Vector3(0.6, 0.5, 0.6), Assets.material("wood"), randf() * TAU, false)


## Stack of real crate models, `levels` high.
## Straight beam from a to b (any direction), square section t x t. Decor only.
func beam(a: Vector3, b: Vector3, t: float, mat: Material, t2 := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(t, a.distance_to(b), t if t2 < 0.0 else t2)
	mi.mesh = bm
	mi.material_override = mat
	geo.add_child(mi)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.global_transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	return mi


## Rubber-tyred gantry crane straddling the container yard: braced legs on
## wheel bogies, box girders with walkways and rails, a trolley with its
## machinery house, hoist ropes and a container spreader, and the driver's cab.
func _gantry_crane(paint: Material) -> void:
	var dark := Assets.tinted("metal", Color(0.55, 0.55, 0.55))
	var tyre := StandardMaterial3D.new()
	tyre.albedo_color = Color(0.06, 0.06, 0.06)
	tyre.roughness = 0.95
	var xs := [-24.0, 24.0]
	var z0 := -52.0
	var z1 := -20.0
	var top := 18.0
	for x: float in xs:
		# wheel bogie beam along the rail, with two tyre pairs at each end
		box(Vector3(x, 1.25, (z0 + z1) * 0.5), Vector3(1.3, 0.9, z1 - z0 + 3.0), paint, 0, false)
		for z: float in [z0 - 1.0, z0 + 1.0, z1 - 1.0, z1 + 1.0]:
			for side: float in [-0.75, 0.75]:
				var w := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.75
				cm.bottom_radius = 0.75
				cm.height = 0.55
				w.mesh = cm
				w.material_override = tyre
				w.position = Vector3(x + side, 0.75, z)
				w.rotation.z = PI * 0.5
				geo.add_child(w)
		for z: float in [z0, z1]:
			# tapered leg: wide box at the foot, slimmer above (collides)
			box(Vector3(x, 1.7 + 4.0, z), Vector3(1.5, 8.0, 1.5), paint)
			box(Vector3(x, 9.7 + (top - 9.7) * 0.5, z), Vector3(1.1, top - 9.7, 1.1), paint)
		# portal frame between the legs: tie beams and X bracing
		box(Vector3(x, 10.0, (z0 + z1) * 0.5), Vector3(0.8, 0.9, z1 - z0), paint, 0, false)
		box(Vector3(x, top - 1.6, (z0 + z1) * 0.5), Vector3(0.8, 0.8, z1 - z0), paint, 0, false)
		var zm := (z0 + z1) * 0.5
		for seg: Array in [[z0, zm], [zm, z1]]:
			beam(Vector3(x, 2.2, seg[0]), Vector3(x, 10.0, seg[1]), 0.35, paint)
			beam(Vector3(x, 2.2, seg[1]), Vector3(x, 10.0, seg[0]), 0.35, paint)
	for z: float in [z0, z1]:
		# box girder with a walkway, handrail posts and the trolley rail
		box(Vector3(0, top + 0.9, z), Vector3(52, 1.8, 1.3), paint, 0, false)
		box(Vector3(0, top + 1.86, z), Vector3(52, 0.12, 2.4), dark, 0, false)
		box(Vector3(0, top + 2.0, z + (0.2 if z == z0 else -0.2)), Vector3(52, 0.18, 0.12), dark, 0, false)
		var outer := -1.15 if z == z0 else 1.15
		box(Vector3(0, top + 2.95, z + outer), Vector3(52, 0.06, 0.06), paint, 0, false)
		box(Vector3(0, top + 2.45, z + outer), Vector3(52, 0.05, 0.05), paint, 0, false)
		var px := -25.5
		while px <= 25.6:
			box(Vector3(px, top + 2.45, z + outer), Vector3(0.06, 1.0, 0.06), paint, 0, false)
			px += 2.5
		# knee braces from leg to girder
		for x: float in xs:
			var inward := -signf(x)
			beam(Vector3(x, top - 4.0, z), Vector3(x + inward * 4.5, top, z), 0.45, paint)
		# red obstruction lights on the girder ends
		for x: float in [-25.8, 25.8]:
			var l := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.18
			sm.height = 0.36
			l.mesh = sm
			var lm := StandardMaterial3D.new()
			lm.albedo_color = Color(1, 0.1, 0.05)
			lm.emission_enabled = true
			lm.emission = Color(1, 0.08, 0.04)
			lm.emission_energy_multiplier = 3.0
			l.material_override = lm
			l.position = Vector3(x, top + 2.1, z)
			geo.add_child(l)
	# end ties across the yard at girder height
	for x: float in xs:
		box(Vector3(x, top + 0.9, (z0 + z1) * 0.5), Vector3(1.3, 1.6, z1 - z0), paint, 0, false)
	# trolley: frame across both girders, machinery house, ropes and spreader
	var tx := 4.0
	for dz: float in [-1.6, 1.6]:
		box(Vector3(tx + dz, top + 2.6, (z0 + z1) * 0.5), Vector3(0.6, 0.9, z1 - z0 + 1.0), paint, 0, false)
	box(Vector3(tx, top + 4.0, -36.0), Vector3(4.6, 2.6, 7.0), Assets.tinted("shutter", Color(0.95, 0.95, 0.92)), 0, false)
	box(Vector3(tx, top + 5.4, -36.0), Vector3(4.8, 0.2, 7.2), dark, 0, false)
	var hook_y := 8.4
	for c: Vector3 in [Vector3(-1.2, 0, -1.4), Vector3(1.2, 0, -1.4), Vector3(-1.2, 0, 1.4), Vector3(1.2, 0, 1.4)]:
		beam(Vector3(tx + c.x, top + 2.4, -36.0 + c.z), Vector3(tx + c.x * 0.8, hook_y + 0.6, -36.0 + c.z * 0.8), 0.05, dark)
	box(Vector3(tx, hook_y + 0.4, -36.0), Vector3(2.6, 0.5, 6.2), paint, PI * 0.5, false)
	box(Vector3(tx, hook_y, -36.0), Vector3(2.44, 0.25, 6.06), dark, PI * 0.5, false)
	# a container hanging from the spreader
	var cmat := Assets.tinted("container", Color(0.62, 0.78, 1.0))
	box(Vector3(tx, hook_y - 1.4, -36.0), Vector3(2.44, 2.6, 6.06), cmat, 0, false)
	# driver's cab under the girder, next to the trolley path
	box(Vector3(tx + 3.6, top - 1.4, z1 - 0.2), Vector3(2.2, 2.2, 2.2), Assets.tinted("shutter", Color(0.95, 0.95, 0.92)), 0, false)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.1, 0.14, 0.16, 0.7)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.8
	glass.roughness = 0.05
	box(Vector3(tx + 3.6, top - 1.3, z1 - 1.32), Vector3(2.0, 1.4, 0.05), glass, 0, false)


func crate_stack(pos: Vector3, levels: int) -> void:
	var kinds := ["crate", "crate_old", "crate"]
	var y := 0.0
	for i in levels:
		var name: String = kinds[(int(absf(pos.x * 3.0 + pos.z)) + i) % kinds.size()]
		var n := prop(name, pos + Vector3(0, y, 0), Vector3(1.2, 1.0, 1.2), Assets.material("wood"), randf_range(-0.15, 0.15), true, 1.7)
		var h := 1.0
		for c in n.get_children():
			if c is CollisionShape3D:
				h = (c.shape as BoxShape3D).size.y
		y += h


func _lamp(pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.omni_range = 12.0
	l.light_energy = 1.2
	l.light_color = Color(1.0, 0.92, 0.78)
	l.shadow_enabled = false
	add_child(l)


func _gameplay_points() -> void:
	var spots := [
		[Vector3(-41, 3.55, -8.2), "safe"], [Vector3(-30, 0, -7.5), "crate"], [Vector3(-44, 0, 6), "crate"], [Vector3(-22, 0, 1.5), "toolbox"],
		[Vector3(36, 3.65, 7.5), "safe"], [Vector3(26.5, 3.65, 0.5), "toolbox"], [Vector3(26, 0, 8), "crate"], [Vector3(38, 0, 0), "toolbox"],
		[Vector3(3.0, 0.0, -35.8), "safe"], [Vector3(-20, 0, -36), "crate"], [Vector3(24, 0, -36), "crate"], [Vector3(8, 0, -27.5), "toolbox"],
		[Vector3(-18, 0, 40), "toolbox"], [Vector3(25, 0, 36), "crate"], [Vector3(2, 0, 14), "crate"],
		[Vector3(39, 0, -40), "crate"], [Vector3(-54, 0, 10), "crate"], [Vector3(-54, 0, -40), "toolbox"],
		[Vector3(-48, 0, 44.5), "toolbox"], [Vector3(-38.5, 0, 38), "crate"],
		[Vector3(53, 3.75, 20.5), "safe"], [Vector3(46, 0, 10), "crate"], [Vector3(54, 0, 17), "toolbox"],
	]
	for sp in spots:
		loot_crate(sp[0], sp[1])
	enemy_posts = [
		{"pos": Vector3(-32, 0, 0), "count": 4, "radius": 9.0},
		{"pos": Vector3(-36, 3.55, -7.5), "count": 1, "radius": 3.0},
		{"pos": Vector3(32, 0, 4), "count": 3, "radius": 5.0},
		{"pos": Vector3(33, 3.65, 4), "count": 2, "radius": 4.0},
		{"pos": Vector3(0, 0, -36), "count": 4, "radius": 14.0},
		{"pos": Vector3(0, 0, 10), "count": 3, "radius": 12.0},
		{"pos": Vector3(44, 0, -40), "count": 3, "radius": 8.0},
		{"pos": Vector3(-42, 0, 22), "count": 2, "radius": 6.0},
		{"pos": Vector3(-44, 0, 40), "count": 2, "radius": 5.0},
		{"pos": Vector3(50, 0, 15), "count": 2, "radius": 4.0},
		{"pos": Vector3(50, 3.75, 15), "count": 1, "radius": 3.0},
	]
	reinforcement_points = [Vector3(55, 0, -10), Vector3(20, 0, -56), Vector3(-20, 0, -56), Vector3(55, 0, 20), Vector3(-50, 0, -20)]


func _bake_navigation() -> void:
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.25
	nm.agent_max_slope = 40.0
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.filter_baking_aabb = AABB(Vector3(-HALF, -1, -HALF), Vector3(HALF * 2, 12, HALF * 2))
	nav_region.navigation_mesh = nm
	nav_region.bake_finished.connect(func(): ready_to_play.emit(), CONNECT_ONE_SHOT)
	nav_region.bake_navigation_mesh(true)
