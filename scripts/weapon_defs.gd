class_name WeaponDefs
## Shooting model (modern tactical-shooter style):
##  spread  hip_spread / ads_spread base cone (degrees, full width), plus
##          hip_move / ads_move at walking speed, plus bloom per shot.
##          The first ADS shot after a pause is near pin-point.
##  recoil  every shot kicks the view up recoil_v (x recoil_first on the
##          first shot, easing to x recoil_settle after ~8 rounds) and sideways recoil_h * pattern_h[shot]; the kick is
##          applied over a few frames, and whatever the player has not pulled
##          down is recovered at recoil_recover after the trigger is released.
##  ballistics  bullets fly at velocity m/s with gravity drop; hits land after
##          the travel time. zero = distance the sight is zeroed at.
##  sprint_to_fire  time to bring the gun up when firing out of a sprint.
## Weapon tuning. Angles are degrees, times are seconds, distances metres.
## View model fields: model_rot turns the model so its barrel points down -Z,
## sight names the mesh used to line up the sights when aiming (or sight_y gives
## the sight-line height directly, measured on the model), rear_z is how far the
## rear sight sits behind the muzzle, so it can be placed in front of the eye,
## hide lists loose parts of the source model that are not part of the gun.
## grip_r / grip_l are where the first-person hands hold the model (model
## space: muzzle at the origin, stock towards +Z): pistol grip and handguard.

const LIST := [
	{
		"id": "m4", "name": "HK416 突擊步槍", "model": "weapon_ar",
		"model_rot": Vector3(0, 0, 0), "sight": "Sights", "sight_mode": "top", "sight_offset": -0.004,
		"mag_node": "", "hide": [], "sight_y": 0.066, "rear_z": 0.54,
		"modes": ["auto", "semi"], "rpm": 780, "damage": 27.0, "head_mult": 2.0,
		"falloff_start": 45.0, "falloff_end": 110.0, "falloff_min": 0.65, "range": 250.0,
		"mag": 30, "reserve": 180, "reload": 2.1, "reload_empty": 2.7,
		"hip_spread": 2.6, "ads_spread": 0.12, "hip_move": 1.6, "ads_move": 0.35, "bloom": 0.18, "bloom_max": 2.0,
		"recoil_v": 0.42, "recoil_h": 0.3, "recoil_first": 1.6, "recoil_settle": 0.55, "recoil_recover": 10.0,
		"pattern_h": [0.0, 0.25, 0.45, 0.35, 0.1, -0.25, -0.5, -0.55, -0.3, 0.05, 0.4, 0.6, 0.45, 0.1, -0.25, -0.5],
		"kick": 1.0, "velocity": 880.0, "sprint_to_fire": 0.16,
		"ads_fov": 0.78, "ads_time": 0.19, "move_mult": 0.97,
		"sound": "ar_shot", "pellets": 1,
		"hip_pos": Vector3(0.17, -0.19, -0.24), "ads_z": -0.22,
		"grip_r": Vector3(0, -0.075, 0.59), "grip_l": Vector3(0, -0.035, 0.29),
	},
	{
		"id": "ak", "name": "AKM 突擊步槍", "model": "weapon_ak",
		"model_rot": Vector3(0, 0, 0), "sight": "", "sight_mode": "top", "sight_offset": -0.006,
		"mag_node": "", "hide": [], "sight_y": 0.05, "rear_z": 0.33,
		"modes": ["auto", "semi"], "rpm": 600, "damage": 36.0, "head_mult": 2.0,
		"falloff_start": 40.0, "falloff_end": 100.0, "falloff_min": 0.7, "range": 250.0,
		"mag": 30, "reserve": 150, "reload": 2.4, "reload_empty": 3.0,
		"hip_spread": 3.0, "ads_spread": 0.18, "hip_move": 1.9, "ads_move": 0.45, "bloom": 0.26, "bloom_max": 2.6,
		"recoil_v": 0.62, "recoil_h": 0.42, "recoil_first": 1.7, "recoil_settle": 0.6, "recoil_recover": 9.0,
		"pattern_h": [0.0, 0.35, 0.7, 0.9, 0.6, 0.2, -0.3, -0.7, -0.9, -0.6, -0.1, 0.4, 0.8, 0.7, 0.2, -0.4],
		"kick": 1.3, "velocity": 715.0, "sprint_to_fire": 0.2,
		"ads_fov": 0.8, "ads_time": 0.22, "move_mult": 0.94,
		"sound": "ak_shot", "pellets": 1,
		"hip_pos": Vector3(0.17, -0.2, -0.36), "ads_z": -0.24,
		"grip_r": Vector3(0, -0.07, 0.625), "grip_l": Vector3(0, -0.03, 0.29),
	},
	{
		"id": "sniper", "name": "M24 狙擊步槍", "model": "weapon_sniper",
		"model_rot": Vector3(0, 0, 0), "sight": "", "sight_mode": "top", "sight_offset": -0.024,
		"mag_node": "", "hide": [], "sight_y": 0.008, "rear_z": 0.7,
		"modes": ["bolt"], "rpm": 48, "damage": 105.0, "head_mult": 2.5,
		"falloff_start": 100.0, "falloff_end": 300.0, "falloff_min": 0.8, "range": 500.0,
		"mag": 5, "reserve": 30, "reload": 3.0, "reload_empty": 3.4,
		"hip_spread": 5.0, "ads_spread": 0.0, "hip_move": 3.0, "ads_move": 1.2, "bloom": 1.0, "bloom_max": 3.0,
		"recoil_v": 3.0, "recoil_h": 0.5, "recoil_first": 1.0, "recoil_recover": 6.0,
		"pattern_h": [0.0, 0.6, -0.6],
		"kick": 2.2, "velocity": 850.0, "zero": 100.0, "sprint_to_fire": 0.3,
		"ads_fov": 0.28, "ads_time": 0.3, "move_mult": 0.88, "scope": true,
		"sound": "sniper_shot", "pellets": 1,
		"hip_pos": Vector3(0.18, -0.2, -0.2), "ads_z": -0.2,
		"grip_r": Vector3(0, -0.06, 0.77), "grip_l": Vector3(0, -0.045, 0.38),
	},
]
