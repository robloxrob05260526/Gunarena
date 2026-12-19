extends Node
## Global state: settings, input map, difficulty and match results.

signal settings_changed
signal noise_made(pos: Vector3, radius: float)

const SETTINGS_PATH := "user://settings.cfg"

var settings := {
	"look_sensitivity": 0.12,      # mouse, degrees per pixel
	"touch_sensitivity": 0.22,     # touch, degrees per pixel
	"aim_sensitivity_mult": 0.6,
	"fov": 78.0,
	"quality": 1,                  # 0 low, 1 medium, 2 high
	"render_scale": 0.85,
	"master_volume": 0.8,
	"invert_y": false,
	"auto_fire": false,
	"aim_assist": true,            # fire automatically when the crosshair is on an enemy (touch)
	"left_fire_button": true,
	"difficulty": 1,               # 0 recruit, 1 veteran, 2 elite
}

var best_score := 0
var stash_value := 0       # total value of everything brought out alive
var last_result := {}
var is_touch := false
var god_mode := false   # test runs only


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	is_touch = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	_setup_input()
	load_settings()


func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W], "move_back": [KEY_S], "move_left": [KEY_A], "move_right": [KEY_D],
		"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "crouch": [KEY_C, KEY_CTRL],
		"lean_left": [KEY_Q], "lean_right": [KEY_E], "reload": [KEY_R], "interact": [KEY_F],
		"grenade": [KEY_G], "heal": [KEY_H], "fire_mode": [KEY_B], "inventory": [KEY_I], "ammo_type": [KEY_T],
		"weapon_1": [KEY_1], "weapon_2": [KEY_2], "weapon_3": [KEY_3], "weapon_next": [KEY_TAB],
		"pause": [KEY_ESCAPE, KEY_P],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
	var buttons := {"fire": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT}
	for action in buttons:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var m := InputEventMouseButton.new()
		m.button_index = buttons[action]
		InputMap.action_add_event(action, m)
	var pad := {
		"fire": JOY_BUTTON_RIGHT_SHOULDER, "aim": JOY_BUTTON_LEFT_SHOULDER, "jump": JOY_BUTTON_A,
		"crouch": JOY_BUTTON_B, "reload": JOY_BUTTON_X, "weapon_next": JOY_BUTTON_Y,
		"sprint": JOY_BUTTON_LEFT_STICK, "pause": JOY_BUTTON_START, "interact": JOY_BUTTON_DPAD_UP,
		"grenade": JOY_BUTTON_DPAD_RIGHT, "heal": JOY_BUTTON_DPAD_LEFT,
	}
	for action in pad:
		var j := InputEventJoypadButton.new()
		j.button_index = pad[action]
		InputMap.action_add_event(action, j)


const RENDER_OVERRIDE := "user://render_override.cfg"


func set_setting(key: String, value) -> void:
	settings[key] = value
	save_settings()
	if key == "quality":
		_write_render_override()
	settings_changed.emit()


## "極致" quality runs the Forward+ renderer (ambient occlusion, indirect light,
## reflections, volumetric fog). The renderer is picked at start-up, so the
## choice is written to an override file read by project.godot and applies
## after a restart.
func _write_render_override() -> void:
	var cfg := ConfigFile.new()
	if settings.quality >= 3:
		cfg.set_value("rendering", "renderer/rendering_method", "forward_plus")
		cfg.set_value("rendering", "renderer/rendering_method.mobile", "forward_plus")
		cfg.save(RENDER_OVERRIDE)
	elif FileAccess.file_exists(RENDER_OVERRIDE):
		DirAccess.remove_absolute(RENDER_OVERRIDE)


func is_forward_plus() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


func needs_restart() -> bool:
	return (settings.quality >= 3) != is_forward_plus()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		if is_touch:
			settings.quality = 1
		return
	for k in settings.keys():
		settings[k] = cfg.get_value("settings", k, settings[k])
	best_score = cfg.get_value("stats", "best_score", 0)
	stash_value = cfg.get_value("stats", "stash_value", 0)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings.keys():
		cfg.set_value("settings", k, settings[k])
	cfg.set_value("stats", "best_score", best_score)
	cfg.set_value("stats", "stash_value", stash_value)
	cfg.save(SETTINGS_PATH)


func record_result(result: Dictionary) -> void:
	last_result = result
	stash_value += int(result.get("extracted_value", 0))
	if result.get("score", 0) > best_score:
		best_score = result.score
	save_settings()


func make_noise(pos: Vector3, radius: float) -> void:
	noise_made.emit(pos, radius)


## Applies the graphics preset to a match's environment and sun.
func apply_graphics(env: Environment, sun: DirectionalLight3D) -> void:
	var q: int = mini(settings.quality, 3)
	var fplus := is_forward_plus()
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = settings.render_scale
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][q]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][q]
	if env:
		env.glow_enabled = q >= 1
		env.fog_enabled = true
		# effects only the Forward+ renderer draws
		env.ssao_enabled = fplus
		env.ssil_enabled = fplus
		env.ssr_enabled = fplus
		env.volumetric_fog_enabled = fplus
		if fplus:
			env.ssao_radius = 1.2
			env.ssao_intensity = 2.2
			env.ssao_light_affect = 0.15
			env.ssil_radius = 4.0
			env.ssil_intensity = 0.8
			env.ssr_max_steps = 48
			env.volumetric_fog_density = 0.0015
			env.volumetric_fog_albedo = Color(0.85, 0.85, 0.82)
			env.volumetric_fog_anisotropy = 0.6
			env.volumetric_fog_length = 80.0
			env.fog_density *= 0.35
	if sun:
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = [35.0, 60.0, 90.0, 120.0][q]
		sun.directional_shadow_mode = [DirectionalLight3D.SHADOW_ORTHOGONAL, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
			DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS][q]
		sun.directional_shadow_blend_splits = q >= 2
		sun.light_volumetric_fog_energy = 0.6
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 4096][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	AudioServer.set_bus_volume_db(0, linear_to_db(max(settings.master_volume, 0.0001)))


func difficulty_value(values: Array):
	return values[clampi(settings.difficulty, 0, values.size() - 1)]
