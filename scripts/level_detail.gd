class_name LevelDetail
extends RefCounted
## Ground-level detail added after the level is built, each kind merged into
## one mesh (one draw call) so it stays cheap on phones:
##  - contact shade: soft dark patches under everything standing on the ground
##    (the Mobile renderer has no ambient occlusion)
##  - painted yard markings, worn asphalt patches, manholes (ambientCG decals, CC0)
##  - rain grime streaks down building and perimeter walls

const DECALS := "res://assets/textures/decals/"

var lvl: Level
var footprints: Array = []   # [centre (y = 0), size (x, z), rot_y]
var walls: Array = []        # [a, b, h, thickness]
var _rng := RandomNumberGenerator.new()


func _init(level: Level) -> void:
	lvl = level
	_rng.seed = 1234


func build() -> void:
	_contact_shade()
	_markings()
	_wall_grime()


## Merges every primitive mesh (boxes, cylinders, beams) of the level that
## shares a material into one mesh per 40 m cell: the map is built from
## thousands of boxes, which as separate objects cost a draw call each.
## Collision shapes stay where they are.
func merge_geometry() -> void:
	var groups := {}
	var inv := lvl.geo.global_transform.affine_inverse()
	for n in lvl.geo.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not (mi.mesh is PrimitiveMesh) or mi.material_override == null or not mi.visible:
			continue
		if mi.get_parent() != lvl.geo and not (mi.get_parent() is StaticBody3D or mi.get_parent().get_class() == "Node3D"):
			continue
		var xf := inv * mi.global_transform
		var cell := Vector2i(floori(xf.origin.x / 40.0), floori(xf.origin.z / 40.0))
		var key := [mi.material_override, cell, mi.cast_shadow]
		if not groups.has(key):
			groups[key] = []
		groups[key].append([mi, xf])
	for key in groups:
		var list: Array = groups[key]
		if list.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for e in list:
			st.append_from(e[0].mesh, 0, e[1])
		var out := MeshInstance3D.new()
		out.mesh = st.commit()
		out.material_override = key[0]
		out.cast_shadow = key[2]
		lvl.geo.add_child(out)
		for e in list:
			(e[0] as MeshInstance3D).queue_free()


# ------------------------------------------------------------------ helpers
static func _mat(tex_name: String, blend_mul := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	if blend_mul:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	if tex_name != "" and ResourceLoader.exists(DECALS + tex_name + ".webp"):
		m.albedo_texture = load(DECALS + tex_name + ".webp")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Adds a quad: centre c, half-extents along u and v, uv rect (x, y, w, h).
static func _quad(st: SurfaceTool, c: Vector3, u: Vector3, v: Vector3, uv: Rect2, normal: Vector3) -> void:
	var p: Array[Vector3] = [c - u - v, c + u - v, c + u + v, c - u + v]
	var t: Array[Vector2] = [uv.position + Vector2(0, uv.size.y), uv.position + uv.size, uv.position + Vector2(uv.size.x, 0), uv.position]
	for i in [0, 2, 1, 0, 3, 2]:
		st.set_normal(normal)
		st.set_uv(t[i])
		st.add_vertex(p[i])


func _commit(st: SurfaceTool, mat: Material, name: String) -> void:
	var mesh := st.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lvl.geo.add_child(mi)


## Soft-edged dark rectangle (alpha) used for contact shade (generated, not a picture).
static func _shade_texture() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var dx := absf(x + 0.5 - n * 0.5) / (n * 0.5)
			var dy := absf(y + 0.5 - n * 0.5) / (n * 0.5)
			var e := 1.0 - smoothstep(0.25, 1.0, maxf(dx, dy))
			img.set_pixel(x, y, Color(0.02, 0.02, 0.025, 0.78 * e))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ passes
func _contact_shade() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	for f in footprints:
		var c: Vector3 = f[0]
		var s: Vector2 = f[1]
		if s.x > 40.0 or s.y > 40.0:
			continue  # ground slabs and aprons
		var b := Basis(Vector3.UP, f[2])
		var margin := clampf(minf(s.x, s.y) * 0.5, 0.25, 0.9)
		var u := b * Vector3(s.x * 0.5 + margin, 0, 0)
		var v := b * Vector3(0, 0, s.y * 0.5 + margin)
		_quad(st, Vector3(c.x, 0.03 + 0.0005 * (count % 7), c.z), u, v, Rect2(0, 0, 1, 1), Vector3.UP)
		count += 1
	var m := _mat("")
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _shade_texture()
	m.texture_repeat = false
	m.render_priority = -1
	_commit(st, m, "ContactShade")


func _free_spot(p: Vector3, r: float) -> bool:
	for f in footprints:
		var c: Vector3 = f[0]
		var s: Vector2 = f[1]
		if s.x > 40.0 or s.y > 40.0:
			continue
		if absf(p.x - c.x) < s.x * 0.5 + r + 0.5 and absf(p.z - c.z) < s.y * 0.5 + r + 0.5:
			return false
	return true


func _markings() -> void:
	# yellow lane lines along the main yard roads (one solid line out of the atlas)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line_uv := Rect2(0, 0.53, 1, 0.05)
	var lanes := [[Vector3(-45, 0, -36.5), Vector3(45, 0, -36.5)], [Vector3(-45, 0, -19.0), Vector3(45, 0, -19.0)],
		[Vector3(-45, 0, -54.0), Vector3(45, 0, -54.0)], [Vector3(-2, 0, -15), Vector3(-2, 0, 46)], [Vector3(3, 0, -15), Vector3(3, 0, 46)]]
	for l in lanes:
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var dir := (b - a).normalized()
		var side := Vector3.UP.cross(dir)
		var seg := 4.0
		var t := 0.0
		while t < a.distance_to(b):
			var c := a + dir * (t + seg * 0.5)
			c.y = 0.035
			_quad(st, c, dir * seg * 0.5, side * 0.09, line_uv, Vector3.UP)
			t += seg
	var lm := _mat("line_edge")
	lm.albedo_color = Color(0.85, 0.8, 0.7, 0.85)  # worn paint
	_commit(st, lm, "LaneLines")
	# arrows and walking-route signs on the open asphalt
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(0.5, 0, 38), Vector3(0.5, 0, 14), Vector3(-20, 0, -28), Vector3(18, 0, -28)]:
		_quad(st, Vector3(p.x, 0.036, p.z), Vector3(1.1, 0, 0), Vector3(0, 0, 1.1), Rect2(0, 0, 1, 1), Vector3.UP)
	_commit(st, _mat("line_dash"), "Arrows")
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-26, 0, 20), Vector3(28, 0, 20)]:
		_quad(st, Vector3(p.x, 0.036, p.z), Vector3(0.9, 0, 0), Vector3(0, 0, 0.9), Rect2(0, 0, 1, 1), Vector3.UP)
	_commit(st, _mat("crosswalk"), "WalkSigns")
	# worn patches, oil stains and manholes scattered where nothing stands
	for kind: Array in [["asphalt_damage", 26, 1.6, 3.2], ["manhole", 8, 0.45, 0.45]]:
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var placed := 0
		var tries := 0
		while placed < kind[1] and tries < 400:
			tries += 1
			var r: float = _rng.randf_range(kind[2], kind[3])
			var p := Vector3(_rng.randf_range(-50, 50), 0, _rng.randf_range(-55, 55))
			if not _free_spot(p, r):
				continue
			var b := Basis(Vector3.UP, _rng.randf() * TAU)
			_quad(st, Vector3(p.x, 0.033 + placed * 0.0002, p.z), b * Vector3(r, 0, 0), b * Vector3(0, 0, r), Rect2(0, 0, 1, 1), Vector3.UP)
			placed += 1
		var m := _mat(kind[0])
		if kind[0] == "manhole":
			m.metallic = 0.4
			m.roughness = 0.6
		_commit(st, m, "Ground_" + kind[0])


func _wall_grime() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var variants := [Rect2(0, 0, 0.5, 1), Rect2(0.5, 0, 0.5, 1)]
	for w in walls:
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		var h: float = w[2]
		var t: float = w[3]
		if h < 2.5:
			continue
		var dir := (b - a).normalized()
		var n := Vector3.UP.cross(dir)
		var length := a.distance_to(b)
		var x := _rng.randf_range(0.5, 3.0)
		while x < length - 1.0:
			var wdt := _rng.randf_range(1.4, 2.6)
			var hgt := minf(h * _rng.randf_range(0.45, 0.8), h - 0.1)
			for side: float in [-1.0, 1.0]:
				var c: Vector3 = a + dir * x + n * side * (t * 0.5 + 0.012) + Vector3(0, h - hgt * 0.5 - 0.05, 0)
				_quad(st, c, dir * wdt * 0.5, Vector3(0, hgt * 0.5, 0), variants[_rng.randi() % 2], n * side)
			x += wdt + _rng.randf_range(1.5, 5.0)
	var m := _mat("stain_a")
	m.albedo_color = Color(0.55, 0.55, 0.52, 0.85)
	_commit(st, m, "WallGrime")
