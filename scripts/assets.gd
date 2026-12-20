extends Node
## Asset registry.
##
## Gameplay code asks for assets by logical name ("concrete", "weapon_ar",
## "soldier"). This file maps those names to the CC0 files under res://assets/
## (sources in assets/CREDITS.md) and falls back to a plain stand-in when a
## file is missing, so the game always runs.

const TEX_DIR := "res://assets/textures/"
const MODEL_DIR := "res://assets/models/"

## logical material -> [texture set folder, fallback colour, world tile size in metres]
const MATERIALS := {
	"concrete": ["concrete_floor_worn_001", Color(0.56, 0.55, 0.52), 4.0],
	"cracked": ["cracked_concrete", Color(0.5, 0.5, 0.48), 4.0],
	"asphalt": ["asphalt_02", Color(0.17, 0.17, 0.18), 5.0],
	"ground": ["gravel_concrete", Color(0.42, 0.39, 0.33), 3.0],
	"wall": ["concrete_wall_008", Color(0.66, 0.64, 0.6), 3.0],
	"metal": ["metal_plate", Color(0.32, 0.33, 0.35), 2.0],
	"rust": ["rusty_metal_02", Color(0.42, 0.25, 0.15), 2.0],
	"container": ["rusty_metal_02", Color(0.75, 0.75, 0.75), 2.6],
	"wood": ["brown_planks_05", Color(0.55, 0.4, 0.25), 2.0],
	"roof": ["corrugated_iron_02", Color(0.35, 0.37, 0.4), 2.5],
	"rusty_roof": ["rusty_corrugated_iron", Color(0.45, 0.3, 0.2), 2.5],
	"brick": ["painted_worn_brick", Color(0.6, 0.55, 0.5), 1.8],
	"red_brick": ["large_red_bricks", Color(0.5, 0.3, 0.25), 1.0],
	"plaster": ["painted_plaster_wall", Color(0.75, 0.73, 0.7), 3.0],
	"pavers": ["concrete_pavers_02", Color(0.55, 0.55, 0.53), 3.0],
	"shutter": ["painted_metal_shutter", Color(0.4, 0.42, 0.45), 3.0],
	"water": ["", Color(0.05, 0.12, 0.15), 8.0],
}

## logical model -> path under assets/models
const MODELS := {
	"weapon_ar": "guns/fp/ar.glb",
	"weapon_ak": "guns/fp/k47.glb",
	"weapon_sniper": "guns/fp/s98.glb",
	"tp_ar": "guns/tp/ar.glb",
	"tp_ak": "guns/tp/k47.glb",
	"soldier": "soldier/soldier.glb",
	"op_egret": "operators/egret.glb",
	"op_soldier": "operators/soldier_raw.glb",
	"op_vanguard": "operators/vanguard.glb",
	"anim_library": "characters/quaternius_ual/AnimationLibrary_Godot_Standard.gltf",
	"crate": "props/wooden_military_crate.glb",
	"crate_old": "props/old_military_crate.glb",
	"barrel": "props/barrel_03.glb",
	"tote": "props/plastic_crate_02.glb",
	"car": "props/m5_car.glb",
	"street_lamp": "props/m5_lamp.glb",
	"jerrycan": "props/metal_jerrycan.glb",
	"jerrycan_green": "props/metal_jerrycan.glb",
	"propane": "props/propane_tank.glb",
	"lpg": "props/small_lpg_tank.glb",
	"generator": "props/portable_generator.glb",
	"barrier": "props/concrete_road_barrier_02.glb",
	"barrier_2": "props/m5_barrier.glb",
	"utility_box": "props/m5_ubox.glb",
	"utility_box_2": "props/utility_box_02.glb",
	"power_box": "props/c_pbox.glb",
	"toolbox": "props/metal_toolbox.glb",
	"hand_truck": "props/c_cart.glb",
	"shelf": "props/c_shelf.glb",
	"extinguisher": "props/c_ext.glb",
	"hang_lamp": "props/c_hlamp.glb",
	"aircon": "props/m5_aircon.glb",
	"hydrant": "props/m5_hydrant.glb",
	"trash": "props/m5_trash.glb",
	"tyre": "props/m5_tyre.glb",
	"cement": "props/m5_cement.glb",
	"trashbag": "props/m5_bag.glb",
	"lifebuoy": "props/lifebuoy.glb",
	"buoy": "props/ocean_buoy.glb",
	"container": "vehicles/v_cont.glb",
	"truck": "vehicles/v_ural.glb",
	"van": "vehicles/v_van.glb",
	"wreck_1": "vehicles/v_wreck1.glb",
	"wreck_2": "vehicles/v_wreck2.glb",
	"burnt_1": "vehicles/v_burnt1.glb",
	"burnt_2": "vehicles/v_burnt2.glb",
	"safe": "loot/safe_kp.glb",
	"safe_heavy": "loot/safe_heavy.glb",
	"loot_toolbox": "loot/tool_red.glb",
	"loot_toolbox_2": "loot/tool_blue.glb",
	"weapon_crate": "loot/wpn_green.glb",
	"weapon_case": "loot/wpn_case.glb",
	"ammo_crate": "loot/wpn_wood.glb",
	"file_cabinet": "loot/drw_green.glb",
	"pickup_ammo": "props/ammo_box.glb",
	"pickup_med": "props/medical_box.glb",
	"pickup_grenade": "props/ammo_box.glb",
	"pickup_intel": "props/metal_toolbox.glb",
}

const SKY := "res://assets/sky/sky.jpg"

var _materials := {}
var _tinted := {}
var _scenes := {}
var _aabbs := {}


func material(name: String) -> StandardMaterial3D:
	if _materials.has(name):
		return _materials[name]
	var d: Array = MATERIALS.get(name, MATERIALS.concrete)
	var m := StandardMaterial3D.new()
	m.albedo_color = d[1]
	m.roughness = 0.85
	var files := _files_in(TEX_DIR + String(d[0])) if d[0] != "" else PackedStringArray()
	var albedo := _pick(files, ["_diff", "albedo", "basecolor", "color"])
	if albedo != "":
		m.albedo_texture = load(albedo)
		m.albedo_color = Color.WHITE
	var normal := _pick(files, ["nor_gl", "normal"])
	if normal != "":
		m.normal_enabled = true
		m.normal_texture = load(normal)
	var arm := _pick(files, ["_arm"])
	if arm != "":
		# packed: R = ambient occlusion, G = roughness, B = metallic
		var t: Texture2D = load(arm)
		m.ao_enabled = true
		m.ao_texture = t
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness_texture = t
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.roughness = 1.0
		m.metallic_texture = t
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.metallic = 1.0
	else:
		var rough := _pick(files, ["_rough"])
		if rough != "":
			m.roughness_texture = load(rough)
			m.roughness = 1.0
		var ao := _pick(files, ["_ao"])
		if ao != "":
			m.ao_enabled = true
			m.ao_texture = load(ao)
	if name == "water":
		m.roughness = 0.04
		m.metallic = 0.2
		m.metallic_specular = 0.9
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3.ONE / float(d[2])
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials[name] = m
	return m


## Same material with a colour tint (painted containers).
func tinted(name: String, tint: Color) -> StandardMaterial3D:
	var key := name + tint.to_html()
	if not _tinted.has(key):
		var m: StandardMaterial3D = material(name).duplicate()
		m.albedo_color = tint
		_tinted[key] = m
	return _tinted[key]


## Multiplies every surface colour of a model instance (painted containers).
static func tint_model(inst: Node, tint: Color) -> void:
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as BaseMaterial3D
			if src:
				var m: BaseMaterial3D = src.duplicate()
				m.albedo_color = src.albedo_color * tint
				mi.set_surface_override_material(i, m)


func has_model(name: String) -> bool:
	return MODELS.has(name) and ResourceLoader.exists(MODEL_DIR + MODELS[name])


## Returns a new instance of the named model, or null when it is missing.
func model(name: String) -> Node3D:
	if not _scenes.has(name):
		_scenes[name] = load(MODEL_DIR + MODELS[name]) if has_model(name) else null
	var ps: PackedScene = _scenes[name]
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate()
	return inst


## Bounding box of a model in its own space (cached per model).
func model_aabb(name: String, inst: Node3D) -> AABB:
	if not _aabbs.has(name):
		_aabbs[name] = aabb_of(inst)
	return _aabbs[name]


static func aabb_of(root: Node) -> AABB:
	var out := AABB()
	var first := true
	for c in root.find_children("*", "VisualInstance3D", true, false):
		var vi := c as VisualInstance3D
		if not vi.visible:
			continue
		var t := Transform3D()
		var cur: Node = vi
		while cur and cur != root:
			if cur is Node3D:
				t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var b := t * vi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


func sky_texture() -> Texture2D:
	return load(SKY) if ResourceLoader.exists(SKY) else null


func _files_in(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for f in ResourceLoader.list_directory(dir):
		if not f.ends_with("/"):
			out.append(dir.path_join(f))
	return out


func _pick(files: PackedStringArray, keys: Array) -> String:
	for k in keys:
		for f in files:
			var low := f.get_file().to_lower()
			if k in low and low.get_extension() in ["png", "jpg", "jpeg", "webp", "exr", "hdr"]:
				return f
	return ""
