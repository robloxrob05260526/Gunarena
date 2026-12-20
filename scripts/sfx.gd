extends Node
## Sound player. Looks up sounds by name in res://assets/sfx/.
## "step" matches step.ogg or any variant such as step_1.ogg, step_02.wav;
## a variant is picked at random each time. Missing sounds are silent.

const DIR := "res://assets/sfx/"
const POOL_2D := 12
const POOL_3D := 24

## logical sound -> file name prefixes of the recordings in assets/sfx
const ALIASES := {
	"ar_shot": ["ar15_shot_near"], "ak_shot": ["ak47_shot_near"], "sniper_shot": ["tikka_shot_near"],
	"pistol_shot": ["ppq_shot_near"], "enemy_shot": ["ak47_shot_mid", "ar15_shot_mid"],
	"mag_out": ["metal_clink"], "mag_in": ["mag_insert"], "bolt": ["bolt_action_clicks"],
	"dry_fire": ["metal_clink_01"], "weapon_switch": ["metal_clink_02"], "fire_mode": ["ui_mouseclick"],
	"step": ["step_concrete"], "step_metal": ["step_metal"], "land": ["step_concrete"],
	"impact_concrete": ["imp_conc"], "impact_metal": ["imp_metal", "metal_hit"], "impact_flesh": ["imp_flesh"],
	"tail_rifle": ["tail_rifle"], "tail_heavy": ["tail_heavy"], "whiz": ["whiz"], "ricochet": ["ric"],
	"bodyfall": ["bodyfall"], "distant_fire": ["dist"], "firefight": ["firefight"], "step_gravel": ["st_grav"],
	"explosion": ["fw_cannon"], "debris": ["impact_wall_debris"], "grenade_bounce": ["metal_clink"],
	"hitmarker": ["ui_click1"], "headshot": ["ui_switch2"], "kill": ["ui_switch1"],
	"ui_hover": ["ui_rollover"], "ui_click": ["ui_click2", "ui_click3"],
	"pickup": ["ui_switch7"], "objective": ["ui_switch7"], "grenade_pin": ["metal_clink_03"], "shell": ["metal_bing", "metal_clink"],
	"ambience": ["amb_wind", "outdoor_wind_loop"], "waves": ["sea_waves"], "gull": ["seagull"],
}

var _variants := {}      # name -> Array[AudioStream]
var _files := {}         # full base name -> AudioStream
var _p2d: Array[AudioStreamPlayer] = []
var _p3d: Array[AudioStreamPlayer3D] = []
var _i2d := 0
var _i3d := 0
var _loops := {}
var _reverb: AudioEffectReverb
var indoor := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_index()
	# room reverb, faded in while the player is under a roof (set_indoor)
	_reverb = AudioEffectReverb.new()
	_reverb.room_size = 0.55
	_reverb.damping = 0.6
	_reverb.spread = 0.8
	_reverb.predelay_msec = 25.0
	_reverb.wet = 0.0
	_reverb.dry = 1.0
	AudioServer.add_bus_effect(0, _reverb)
	for i in POOL_2D:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_p2d.append(p)
	for i in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.unit_size = 6.0
		p.max_distance = 150.0
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(p)
		_p3d.append(p)


func _index() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	_scan(DIR)
	for alias in ALIASES:
		if _variants.has(alias):
			continue
		for prefix in ALIASES[alias]:
			for base in _files:
				if String(base).begins_with(prefix):
					_add(alias, _files[base])


func _scan(dir: String) -> void:
	for f in ResourceLoader.list_directory(dir):
		if f.ends_with("/"):
			_scan(dir.path_join(f))
			continue
		if not f.get_extension().to_lower() in ["wav", "ogg", "mp3"]:
			continue
		var base := f.get_basename().to_lower()
		var stream: AudioStream = load(dir.path_join(f))
		if stream == null:
			continue
		_files[base] = stream
		_add(base, stream)
		# strip a trailing variant number: step_02 -> step
		var parts := base.rsplit("_", true, 1)
		if parts.size() == 2 and parts[1].is_valid_int():
			_add(parts[0], stream)


func _add(key: String, s: AudioStream) -> void:
	if not _variants.has(key):
		_variants[key] = []
	_variants[key].append(s)


func has(name: String) -> bool:
	return _variants.has(name)


func get_stream(name: String) -> AudioStream:
	var list: Array = _variants.get(name, [])
	return list.pick_random() if list.size() > 0 else null


func play(name: String, volume_db := 0.0, pitch := 1.0) -> void:
	var s := get_stream(name)
	if s == null:
		return
	var p := _p2d[_i2d]
	_i2d = (_i2d + 1) % POOL_2D
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.96, 1.04)
	p.play()


func play_at(name: String, pos: Vector3, volume_db := 0.0, pitch := 1.0, max_dist := 120.0) -> void:
	var s := get_stream(name)
	if s == null:
		return
	var p := _p3d[_i3d]
	_i3d = (_i3d + 1) % POOL_3D
	p.stream = s
	p.global_position = pos
	p.volume_db = volume_db
	p.max_distance = max_dist
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


## Starts or stops a looping 2D sound such as ambience.
func loop(name: String, on: bool, volume_db := -8.0) -> void:
	if on and not _loops.has(name):
		var s := get_stream(name)
		if s == null:
			return
		s = s.duplicate()
		if s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
		elif "loop" in s:
			s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = volume_db
		add_child(p)
		p.play()
		_loops[name] = p
	elif not on and _loops.has(name):
		_loops[name].queue_free()
		_loops.erase(name)


## Fades the room reverb in or out (the player walked under a roof or out).
func set_indoor(on: bool) -> void:
	if on == indoor or _reverb == null:
		return
	indoor = on
	var t := create_tween()
	t.tween_property(_reverb, "wet", 0.22 if on else 0.0, 0.6)


func stop_all_loops() -> void:
	for k in _loops.keys():
		loop(k, false)
