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
	"container": ["container_side", Color(0.75, 0.75, 0.75), 2.6],
	"wood": ["brown_planks_05", Color(0.55, 0.4, 0.25), 2.0],
	"planks": ["dark_planks", Color(0.3, 0.24, 0.18), 2.0],
	"roof": ["corrugated_iron_02", Color(0.35, 0.37, 0.4), 2.5],
	"rusty_roof": ["rusty_corrugated_iron", Color(0.45, 0.3, 0.2), 2.5],
	"shutter": ["painted_metal_shutter", Color(0.4, 0.42, 0.45), 3.0],
	"grate": ["metal_grate_rusty", Color(0.3, 0.25, 0.2), 1.5],
	"water": ["", Color(0.05, 0.12, 0.15), 8.0],
}

## logical model -> path under assets/models
const MODELS := {
	"weapon_ar": "weapons/m4a1/M4A1.fbx",
	"weapon_ak": "weapons/ak_loafbrr/AK.gltf",
	"weapon_sniper": "polyhaven/bolt_action_rifle_7_62/bolt_action_rifle_7_62.gltf",
	"weapon_pistol": "polyhaven/service_pistol/service_pistol.gltf",
	"soldier": "characters/quaternius_ubc/Superhero_Male_FullBody.gltf",
	"anim_library": "characters/quaternius_ual/AnimationLibrary_Godot_Standard.gltf",
	"crate": "polyhaven/wooden_military_crate/wooden_military_crate.gltf",
	"crate_old": "polyhaven/old_military_crate/old_military_crate.gltf",
	"crate_small": "polyhaven/wooden_crate_02/wooden_crate_02.gltf",
	"crate_plastic": "polyhaven/plastic_crate_03/plastic_crate_03.gltf",
	"barrel": "polyhaven/barrel_03/barrel_03.gltf",
	"tote": "polyhaven/industrial_pastic_container/industrial_pastic_container.gltf",
	"car": "polyhaven/covered_car/covered_car.gltf",
	"street_lamp": "polyhaven/street_lamp_01/street_lamp_01.gltf",
	"jerrycan": "polyhaven/metal_jerrycan/metal_jerrycan.gltf",
	"jerrycan_green": "polyhaven/metal_jerrycan_green/metal_jerrycan_green.gltf",
	"propane": "polyhaven/propane_tank/propane_tank.gltf",
	"lpg": "polyhaven/small_lpg_tank/small_lpg_tank.gltf",
	"pipes": "polyhaven/modular_industrial_pipes_01/modular_industrial_pipes_01.gltf",
	"utility_box": "polyhaven/utility_box_01/utility_box_01.gltf",
	"utility_box_2": "polyhaven/utility_box_02/utility_box_02.gltf",
	"toolbox": "polyhaven/metal_toolbox/metal_toolbox.gltf",
	"hand_truck": "polyhaven/hand_truck/hand_truck.gltf",
	"lifebuoy": "polyhaven/lifebuoy/lifebuoy.gltf",
	"buoy": "polyhaven/ocean_buoy/ocean_buoy.gltf",
	"pickup_ammo": "polyhaven/ammo_box/ammo_box.gltf",
	"pickup_med": "polyhaven/medical_box/medical_box.gltf",
	"pickup_grenade": "polyhaven/ammo_box/ammo_box.gltf",
	"pickup_intel": "polyhaven/metal_toolbox/metal_toolbox.gltf",
}

const SKY := "res://assets/hdri/simons_town_harbour_2k.hdr"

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
	if name == "weapon_ar":
		_apply_m4_material(inst)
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


func _apply_m4_material(inst: Node3D) -> void:
	var dir := MODEL_DIR + "weapons/m4a1/"
	if not ResourceLoader.exists(dir + "M4A1_Base_Color.png"):
		return
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(dir + "M4A1_Base_Color.png")
	m.normal_enabled = true
	m.normal_texture = load(dir + "M4A1_Normal.png")
	m.metallic = 1.0
	m.metallic_texture = load(dir + "M4A1_Metallic.png")
	m.roughness = 1.0
	m.roughness_texture = load(dir + "M4A1_Roughness.png")
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = m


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
