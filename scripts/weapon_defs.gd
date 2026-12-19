class_name WeaponDefs
## Weapon tuning. Angles are degrees, times are seconds, distances metres.
## View model fields: model_rot turns the model so its barrel points down -Z,
## sight names the mesh used to line up the sights when aiming,
## hide lists loose parts of the source model that are not part of the gun.

const LIST := [
	{
		"id": "m4", "name": "M4 突擊步槍", "model": "weapon_ar",
		"model_rot": Vector3(0, 0, 0), "sight": "Sight", "sight_mode": "top", "sight_offset": -0.006,
		"mag_node": "Magazine", "hide": [],
		"modes": ["auto", "semi"], "rpm": 780, "damage": 27.0, "head_mult": 2.0,
		"falloff_start": 45.0, "falloff_end": 110.0, "falloff_min": 0.65, "range": 250.0,
		"mag": 30, "reserve": 180, "reload": 2.1, "reload_empty": 2.7,
		"hip_spread": 2.4, "ads_spread": 0.1, "move_spread": 1.5, "bloom": 0.22, "bloom_max": 2.4,
		"recoil_v": 0.62, "recoil_h": 0.28, "recoil_recover": 9.0,
		"ads_fov": 0.78, "ads_time": 0.2, "move_mult": 0.97,
		"sound": "ar_shot", "pellets": 1,
		"hip_pos": Vector3(0.17, -0.19, -0.34), "ads_z": -0.22,
	},
	{
		"id": "ak", "name": "AK 突擊步槍", "model": "weapon_ak",
		"model_rot": Vector3(0, 90, 0), "sight": "", "sight_mode": "top", "sight_offset": -0.035,
		"mag_node": "Magazine_001", "hide": ["Bullet", "BulletBox", "BulletFired", "Magazine"],
		"modes": ["auto", "semi"], "rpm": 600, "damage": 36.0, "head_mult": 2.0,
		"falloff_start": 40.0, "falloff_end": 100.0, "falloff_min": 0.7, "range": 250.0,
		"mag": 30, "reserve": 150, "reload": 2.4, "reload_empty": 3.0,
		"hip_spread": 2.8, "ads_spread": 0.16, "move_spread": 1.8, "bloom": 0.3, "bloom_max": 2.8,
		"recoil_v": 0.95, "recoil_h": 0.42, "recoil_recover": 8.0,
		"ads_fov": 0.8, "ads_time": 0.22, "move_mult": 0.94,
		"sound": "ak_shot", "pellets": 1,
		"hip_pos": Vector3(0.17, -0.2, -0.36), "ads_z": -0.24,
	},
	{
		"id": "sniper", "name": "M91 狙擊步槍", "model": "weapon_sniper",
		"model_rot": Vector3(0, 90, 0), "sight": "scope", "sight_mode": "center", "sight_offset": 0.0,
		"mag_node": "", "hide": ["bullet"],
		"modes": ["bolt"], "rpm": 48, "damage": 105.0, "head_mult": 2.5,
		"falloff_start": 100.0, "falloff_end": 300.0, "falloff_min": 0.8, "range": 500.0,
		"mag": 5, "reserve": 30, "reload": 3.0, "reload_empty": 3.4,
		"hip_spread": 4.0, "ads_spread": 0.0, "move_spread": 3.0, "bloom": 1.0, "bloom_max": 3.0,
		"recoil_v": 3.2, "recoil_h": 0.6, "recoil_recover": 5.0,
		"ads_fov": 0.28, "ads_time": 0.3, "move_mult": 0.88, "scope": true,
		"sound": "sniper_shot", "pellets": 1,
		"hip_pos": Vector3(0.18, -0.2, -0.3), "ads_z": -0.2,
	},
]
