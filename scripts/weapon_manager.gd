extends Node3D
class_name WeaponManager
## Weapons held by the player: firing, spread, recoil, reload, switching
## and the first-person view model animation.

signal hit_confirmed(head: bool, killed: bool)
signal weapon_changed
signal bullet_landed(pos: Vector3)  # every bullet that hit something (tests, effects)

var player: Player
var guns: Array = []    # gun items carried into the raid (see Items)
var defs: Array = []
var slots: Array = []   # per weapon: {ammo, reserve, lv, item, mode, node, muzzle, mag, base_mag_pos}
var cur := 0

var ads := 0.0
var bloom := 0.0
var cooldown := 0.0
var reload_left := 0.0
var reload_total := 0.0
var reload_empty := false
var switch_left := 0.0
var lowered_left := 0.0
var trigger_released := true
var shots_fired := 0
var shots_hit := 0

var _kick := 0.0
var _kick_vel := 0.0
var _sway := Vector2.ZERO
var _last_look := Vector2.ZERO
var _land := 0.0
var _flash_light: OmniLight3D
var _flash_mesh: MeshInstance3D
var _flash_t := 0.0
var _reload_sounds := []
var _auto_t := 0.0
var _burst := 0
var _since_shot := 0.0
var _side_kick := 0.0

var _auto_on := false
var raise_left := 0.0      # bringing the gun up out of a sprint
var _was_sprinting := false
var firing_now := false    # trigger held and the gun is shooting (player slows a little)
var arms: FpArms           # first-person arms, solved onto the gun after it moves
var _shells := []          # ejected cases: [node, velocity, spin, age]
static var _shell_mesh: Mesh
static var _shell_mat: StandardMaterial3D
const GRAVITY := 9.81

const SWITCH_TIME := 0.45


func _ready() -> void:
	if guns.is_empty():
		guns = [Items.make("k47")]
	for it in guns:
		_add_slot(it)
	slots[cur].node.visible = true
	for i in slots.size():
		_load_initial(i)
	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.75, 0.4)
	_flash_light.omni_range = 6.0
	_flash_light.light_energy = 0.0
	_flash_light.shadow_enabled = false
	add_child(_flash_light)
	_flash_mesh = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	_flash_mesh.mesh = q
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.albedo_color = Color(1.0, 0.7, 0.35)
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var tex_path := "res://assets/textures/fx/muzzle_flash.png"
	if ResourceLoader.exists(tex_path):
		fm.albedo_texture = load(tex_path)
	_flash_mesh.material_override = fm
	_flash_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash_mesh.visible = false
	add_child(_flash_mesh)
	arms = FpArms.create(self)
	if arms:
		arms.get_skeleton().modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL


## Uses the real weapon model when present, otherwise a grey-box stand-in.
func _make_view_model(d: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = d.id
	var inst := Assets.model(d.model)
	if inst:
		var gun := Node3D.new()
		gun.name = "Gun"
		gun.rotation_degrees = d.model_rot
		root.add_child(gun)
		gun.add_child(inst)
		for h in d.hide:
			for n in inst.find_children("*", "Node3D", true, false):
				var nm := String(n.name)
				if nm == h or (h == h.to_lower() and h in nm.to_lower()):
					(n as Node3D).visible = false
		var box := Assets.aabb_of(root)
		# models have the muzzle at z = 0 and the stock towards +Z: slide the
		# gun forward so that when aiming the rear sight is 30 cm from the eye
		if d.has("rear_z"):
			gun.position.z = -0.3 - float(d.ads_z) - float(d.rear_z)
			box = Assets.aabb_of(root)
		var sight_y := box.end.y + float(d.sight_offset)
		if d.has("sight_y"):
			sight_y = float(d.sight_y)
		elif d.sight != "":
			for n in inst.find_children("*", "MeshInstance3D", true, false):
				if String(d.sight).to_lower() in String(n.name).to_lower():
					var sb := _aabb_in(root, n as MeshInstance3D)
					sight_y = (sb.end.y if d.sight_mode == "top" else sb.get_center().y) + float(d.sight_offset)
					break
		root.set_meta("sight_y", sight_y)
		var m := Marker3D.new()
		m.name = "Muzzle"
		m.position = Vector3(0, sight_y - 0.045, box.position.z)
		if d.has("rear_z"):
			m.position = Vector3(0, 0, gun.position.z)  # bore line is the model origin
		root.add_child(m)
	else:
		_greybox_gun(root, d)
		root.set_meta("sight_y", 0.07)
	for c in root.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## Hands onto the gun after it has moved this frame (the arms skeleton runs in
## manual mode so it never lags a frame behind the sway).
func _update_arms(node: Node3D, d: Dictionary, delta: float) -> void:
	if arms == null:
		return
	var sk := arms.get_skeleton()
	var root := sk.owner as Node3D
	var gun: Node3D = node.get_node_or_null("Gun")
	root.visible = node.visible and gun != null and d.has("grip_r")
	if not root.visible:
		return
	arms.gun = gun
	arms.grip_r = d.grip_r
	arms.grip_l = d.grip_l
	arms.left_weight = 0.0
	if reload_left > 0.0:
		var p := 1.0 - reload_left / reload_total
		arms.left_weight = smoothstep(0.08, 0.22, p) * (1.0 - smoothstep(0.62, 0.78, p))
		var mag: Node3D = slot().mag
		if mag:
			arms.left_target = mag.global_position
		else:
			# magazine well, then down to the belt and back while the mag is out
			var well := gun.global_transform * Vector3(0, -0.14, float(d.grip_r.z) - 0.17)
			var out := smoothstep(0.2, 0.35, p) * (1.0 - smoothstep(0.45, 0.6, p))
			arms.left_target = well + (-gun.global_basis.y * 0.18 + gun.global_basis.x * -0.08) * out
	sk.advance(delta)


func _aabb_in(root: Node3D, mi: MeshInstance3D) -> AABB:
	var t := Transform3D()
	var cur: Node = mi
	while cur and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t * mi.get_aabb()


func _greybox_gun(root: Node3D, d: Dictionary) -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.13, 0.13, 0.14)
	dark.metallic = 0.6
	dark.roughness = 0.45
	var length := {"ar": 0.62, "smg": 0.45, "dmr": 0.8}.get(d.id, 0.6) as float
	var parts := [
		["Receiver", Vector3(0, 0, -0.05), Vector3(0.05, 0.075, length * 0.45)],
		["Barrel", Vector3(0, 0.012, -length * 0.5), Vector3(0.025, 0.025, length * 0.55)],
		["Stock", Vector3(0, -0.02, length * 0.25), Vector3(0.04, 0.07, length * 0.3)],
		["Grip", Vector3(0, -0.07, 0.02), Vector3(0.035, 0.09, 0.04)],
		["Mag", Vector3(0, -0.08, -0.09), Vector3(0.03, 0.12, 0.05)],
		["Sight", Vector3(0, 0.055, -0.04), Vector3(0.02, 0.03, 0.06 if d.id != "dmr" else 0.22)],
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		mi.name = p[0]
		var bm := BoxMesh.new()
		bm.size = p[2]
		mi.mesh = bm
		mi.material_override = dark
		mi.position = p[1]
		root.add_child(mi)
	var m := Marker3D.new()
	m.name = "Muzzle"
	m.position = Vector3(0, 0.012, -length * 0.78)
	root.add_child(m)


# ---------------------------------------------------------------- queries
func def() -> Dictionary:
	return defs[cur]


static func def_for(it: Dictionary) -> Dictionary:
	var id: String = Items.GUN_DEF.get(it.k, "ak")
	for wd in WeaponDefs.LIST:
		if wd.id == id:
			return wd
	return WeaponDefs.LIST[0]


func _add_slot(item: Dictionary) -> void:
	var d := def_for(item)
	defs.append(d)
	var node := _make_view_model(d)
	add_child(node)
	node.visible = false
	var muzzle: Node3D = node.find_child("Muzzle", true, false)
	var mag: Node3D = node.find_child(d.mag_node, true, false) if d.mag_node != "" else null
	slots.append({
		"ammo": 0, "reserve": 0, "lv": int(item.get("amT", 0)), "item": item, "cal": Items.DEF[item.k].cal,
		"mode": 0, "node": node, "muzzle": muzzle,
		"mag": mag, "mag_pos": mag.position if mag else Vector3.ZERO,
		"ads_pos": Vector3(0, -float(node.get_meta("sight_y", 0.1)), d.ads_z),
	})


## Picks up a gun found in the raid as the second weapon.
func add_gun(item: Dictionary) -> void:
	guns.append(item)
	_add_slot(item)
	_load_initial(slots.size() - 1)
	select(slots.size() - 1)


func remove_gun(item: Dictionary) -> void:
	var i := guns.find(item)
	if i < 0 or guns.size() < 2:
		return
	_sync(i)
	slots[i].node.queue_free()
	guns.remove_at(i)
	defs.remove_at(i)
	slots.remove_at(i)
	cur = 0
	slots[0].node.visible = true
	reload_left = 0.0
	weapon_changed.emit()


func _pack() -> Dictionary:
	return player.pack


## Rounds already in the magazine stay there; an empty gun loads from the backpack.
func _load_initial(i: int) -> void:
	var s: Dictionary = slots[i]
	var it: Dictionary = s.item
	s.ammo = mini(int(it.get("lm", 0)), int(defs[i].mag))
	if s.ammo == 0:
		_pick_level(s)
		s.ammo = Items.ammo_take(_pack(), s.cal, s.lv, defs[i].mag)
	if s.lv <= 0:
		s.lv = 2
	_sync(i)


## Chooses the best ammo level present in the backpack when the current one ran out.
func _pick_level(s: Dictionary) -> bool:
	var lvls := Items.ammo_levels(_pack(), s.cal)
	if lvls.is_empty():
		return false
	if not lvls.has(s.lv):
		s.lv = lvls[lvls.size() - 1]
	return true


func _sync(i: int) -> void:
	var s: Dictionary = slots[i]
	s.reserve = Items.ammo_count(_pack(), s.cal, s.lv)
	s.item.lm = s.ammo
	s.item.amT = s.lv


func ammo_level() -> int:
	return int(slot().lv)


## Switches to the next ammo level carried (unloads the magazine back into the backpack).
func cycle_ammo() -> String:
	var s := slot()
	var lvls := Items.ammo_levels(_pack(), s.cal).filter(func(l): return l != s.lv)
	if lvls.is_empty() or busy():
		return ""
	var nl: int = lvls[0]
	for l in lvls:
		if l > s.lv:
			nl = l
			break
	if s.ammo > 0:
		var left := Items.ammo_add(_pack(), s.cal, s.lv, s.ammo)
		if left > 0:
			return ""
	s.ammo = 0
	s.lv = nl
	_sync(cur)
	reload()
	return Items.DEF[Items.ammo_key(s.cal, nl)].n


func slot() -> Dictionary:
	return slots[cur]


func has_scope() -> bool:
	return def().get("scope", false)


func ads_fov_mult() -> float:
	return def().ads_fov


func move_mult() -> float:
	return def().move_mult


func recover_rate() -> float:
	return def().recoil_recover


func is_reloading() -> bool:
	return reload_left > 0.0


func busy() -> bool:
	return reload_left > 0.0 or switch_left > 0.0 or lowered_left > 0.0


func mode_name() -> String:
	return {"auto": "全自動", "semi": "半自動", "bolt": "栓動"}[def().modes[slot().mode]]


func current_spread() -> float:
	var d := def()
	var s: float = lerpf(d.hip_spread, d.ads_spread, ads)
	var hs := Vector2(player.velocity.x, player.velocity.z).length()
	s += clampf(hs / Player.WALK, 0.0, 1.4) * lerpf(d.hip_move, d.ads_move, ads)
	s += bloom * lerpf(1.0, 0.3, ads)
	if not player.is_on_floor():
		s += lerpf(5.0, 2.5, ads)
	if player.crouching:
		s *= 0.8
	# first aimed shot after a pause goes where the sights are
	if ads > 0.9 and _since_shot > 0.35:
		s *= 0.25
	return s


func accuracy() -> float:
	return float(shots_hit) / float(shots_fired) if shots_fired > 0 else 0.0


# ---------------------------------------------------------------- actions
func select(i: int) -> void:
	if i == cur or i < 0 or i >= slots.size() or player.dead:
		return
	slots[cur].node.visible = false
	cur = i
	slots[cur].node.visible = true
	reload_left = 0.0
	switch_left = SWITCH_TIME
	bloom = 0.0
	Sfx.play("weapon_switch", -6.0)
	weapon_changed.emit()


func next_weapon() -> void:
	select((cur + 1) % slots.size())


func toggle_mode() -> void:
	var s := slot()
	if def().modes.size() > 1:
		s.mode = (s.mode + 1) % def().modes.size()
		Sfx.play("fire_mode", -6.0)
		weapon_changed.emit()


func reload() -> void:
	var s := slot()
	_sync(cur)
	if s.reserve <= 0 and not busy():
		# current level used up: unload and switch to the best level still carried
		var lvls := Items.ammo_levels(_pack(), s.cal).filter(func(l): return l != s.lv)
		if lvls.size() > 0:
			if s.ammo > 0 and Items.ammo_add(_pack(), s.cal, s.lv, s.ammo) == 0:
				s.ammo = 0
			if s.ammo == 0:
				s.lv = lvls[lvls.size() - 1]
				_sync(cur)
	if busy() or s.ammo >= def().mag or s.reserve <= 0 or player.dead:
		return
	reload_empty = s.ammo == 0
	reload_total = def().reload_empty if reload_empty else def().reload
	reload_left = reload_total
	_reload_sounds = [[0.15, "mag_out"], [0.55, "mag_in"]]
	if def().id == "sniper":
		_reload_sounds = [[0.1, "bolt"], [0.4, "mag_in"], [0.6, "mag_in"], [0.85, "bolt"]]
	elif reload_empty:
		_reload_sounds.append([0.8, "bolt"])


func lower_for(t: float) -> void:
	lowered_left = maxf(lowered_left, t)
	reload_left = 0.0


func land_kick() -> void:
	_land = 1.0


# ---------------------------------------------------------------- update
func _process(delta: float) -> void:
	if player == null or player.dead:
		return
	cooldown -= delta
	_since_shot += delta
	if _since_shot > 0.25:
		_burst = 0
	switch_left = maxf(0.0, switch_left - delta)
	lowered_left = maxf(0.0, lowered_left - delta)
	bloom = maxf(0.0, bloom - delta * 3.0)
	if not player.ui_open:
		_handle_keys()
	_sync(cur)
	var d := def()
	# leaving a sprint: the gun takes a moment to come up before it can fire
	if _was_sprinting and not player.sprinting:
		raise_left = float(d.get("sprint_to_fire", 0.18))
	_was_sprinting = player.sprinting
	raise_left = maxf(0.0, raise_left - delta)
	var want_ads := player.is_aiming() and not player.sprinting and not busy()
	ads = move_toward(ads, 1.0 if want_ads else 0.0, delta / float(d.ads_time))
	_update_reload(delta)
	_update_auto_fire(delta)
	var firing := (player.is_firing() or _auto_on) and not player.sprinting
	firing_now = firing and not busy() and slot().ammo > 0
	if firing:
		var auto: bool = d.modes[slot().mode] == "auto"
		if cooldown <= 0.0 and not busy() and raise_left <= 0.0 and (auto or trigger_released):
			_fire()
			trigger_released = false
	else:
		trigger_released = true
	_animate(delta)


func _handle_keys() -> void:
	if Input.is_action_just_pressed("reload"):
		reload()
	if Input.is_action_just_pressed("fire_mode"):
		toggle_mode()
	if Input.is_action_just_pressed("ammo_type"):
		cycle_ammo()
	if Input.is_action_just_pressed("weapon_next"):
		next_weapon()
	for i in 3:
		if Input.is_action_just_pressed("weapon_%d" % (i + 1)):
			select(i)


func _update_reload(delta: float) -> void:
	if reload_left <= 0.0:
		return
	reload_left -= delta
	var p := 1.0 - reload_left / reload_total
	while _reload_sounds.size() > 0 and p >= _reload_sounds[0][0]:
		Sfx.play(_reload_sounds.pop_front()[1], -4.0)
	if reload_left <= 0.0:
		var s := slot()
		var need: int = def().mag - s.ammo
		s.ammo += Items.ammo_take(_pack(), s.cal, s.lv, need)
		_sync(cur)
		weapon_changed.emit()


## Touch aim assist option: fire automatically when the crosshair is on an enemy.
func _update_auto_fire(delta: float) -> void:
	if not Game.settings.auto_fire or not Game.is_touch:
		_auto_on = false
		return
	_auto_t -= delta
	if _auto_t > 0.0:
		return
	_auto_t = 0.08
	var cam := player.camera
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * float(def().range) * 0.6, 1 | 4, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	_auto_on = not hit.is_empty() and hit.collider.has_method("take_hit") and not hit.collider.dead


func _fire() -> void:
	var d := def()
	var s := slot()
	if s.ammo <= 0:
		Sfx.play("dry_fire", -6.0)
		trigger_released = false
		cooldown = 0.25
		reload()
		return
	s.ammo -= 1
	cooldown = 60.0 / float(d.rpm)
	shots_fired += 1
	var cam := player.camera
	var spread := current_spread()
	var fx := Fx.get_fx(self)
	var muzzle_pos: Vector3 = s.muzzle.global_position
	for i in int(d.pellets):
		_shoot_bullet(cam.global_position, _spread_dir(cam.global_basis, spread), muzzle_pos, fx)
	bloom = minf(bloom + float(d.bloom), float(d.bloom_max))
	# recoil: stance and aiming steady the gun, the first shot kicks harder
	var stance := (0.8 if player.crouching else 1.0) * lerpf(1.0, 0.75, ads)
	var first := float(d.get("recoil_first", 1.0)) if _burst == 0 else 1.0
	# first rounds kick hardest, then the spray settles into a steadier climb
	var climb := lerpf(1.0, float(d.get("recoil_settle", 0.55)), clampf((_burst - 3) / 5.0, 0.0, 1.0))
	var pattern: Array = d.get("pattern_h", [0.0])
	var rv: float = d.recoil_v * stance * first * climb * randf_range(0.93, 1.05)
	var rh: float = d.recoil_h * stance * (float(pattern[_burst % pattern.size()]) + randf_range(-0.25, 0.25))
	player.add_recoil(rv, rh)
	player.shake = minf(0.3, player.shake + rv * 0.03 * float(d.get("kick", 1.0)))
	_burst += 1
	_since_shot = 0.0
	_kick_vel += (8.0 + rv * 2.5) * float(d.get("kick", 1.0)) * lerpf(1.0, 0.6, ads)
	_side_kick = randf_range(-1.0, 1.0)
	_flash_t = 0.05
	_flash_mesh.global_position = muzzle_pos
	_flash_mesh.rotation.z = randf() * TAU
	Sfx.play(d.sound, -2.0)
	if d.modes[s.mode] != "bolt":
		_eject_shell(s.node, d)
	# outdoor echo tail after the crack, as real recordings have
	Sfx.play("tail_heavy" if d.id == "sniper" else "tail_rifle", -9.0 if d.id != "sniper" else -4.0)
	if d.modes[s.mode] == "bolt" and s.ammo > 0:
		get_tree().create_timer(0.45).timeout.connect(func(): Sfx.play("bolt", -4.0))
	Game.make_noise(player.global_position, 90.0)
	weapon_changed.emit()
	_sync(cur)
	if s.ammo == 0:
		get_tree().create_timer(0.3).timeout.connect(reload)


## A spent case flies out of the ejection port to the right, spinning, and
## tinkles on the ground a moment later.
func _eject_shell(node: Node3D, d: Dictionary) -> void:
	var gun: Node3D = node.get_node_or_null("Gun")
	if gun == null or not d.has("grip_r"):
		return
	if _shell_mesh == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0045
		cm.bottom_radius = 0.0055
		cm.height = 0.039
		cm.radial_segments = 8
		cm.rings = 1
		_shell_mesh = cm
		_shell_mat = StandardMaterial3D.new()
		_shell_mat.albedo_color = Color(0.85, 0.62, 0.3)
		_shell_mat.metallic = 0.9
		_shell_mat.roughness = 0.3
	var mi := MeshInstance3D.new()
	mi.mesh = _shell_mesh
	mi.material_override = _shell_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(mi)
	var gb := gun.global_basis.orthonormalized()
	mi.global_position = gun.global_transform * Vector3(0.025, 0.02, float(d.grip_r.z) - 0.2)
	mi.global_basis = gb * Basis(Vector3.RIGHT, PI * 0.5)
	var vel := gb.x * randf_range(2.2, 3.2) + gb.y * randf_range(1.2, 2.0) + gb.z * randf_range(0.2, 0.8) + player.velocity
	_shells.append([mi, vel, Vector3(randf_range(-30, 30), randf_range(-20, 20), randf_range(-30, 30)), 0.0])
	if _shells.size() > 24:
		var old: Array = _shells.pop_front()
		(old[0] as Node3D).queue_free()
	var at := mi.global_position + Vector3(0, -1.4, 0)
	get_tree().create_timer(randf_range(0.45, 0.6)).timeout.connect(func(): Sfx.play_at("shell", at, -14.0, randf_range(0.9, 1.25), 12.0))


func _update_shells(delta: float) -> void:
	for i in range(_shells.size() - 1, -1, -1):
		var sh: Array = _shells[i]
		var n: Node3D = sh[0]
		sh[3] += delta
		if sh[3] > 1.2 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_shells.remove_at(i)
			continue
		sh[1] += Vector3(0, -GRAVITY, 0) * delta
		n.global_position += sh[1] * delta
		var sp: Vector3 = sh[2]
		n.rotate(sp.normalized(), sp.length() * delta)


## One bullet: flies at the weapon's muzzle velocity with gravity drop,
## traced in short segments; damage and hit markers arrive after the travel time.
func _shoot_bullet(from: Vector3, dir: Vector3, muzzle_pos: Vector3, fx: Fx) -> void:
	var d := def()
	var v: float = d.get("velocity", 800.0)
	var zero: float = d.get("zero", 50.0)
	# sights are zeroed: tilt the barrel up so the bullet crosses the line at `zero` metres
	var lift := 0.5 * GRAVITY * pow(zero / v, 2) / zero
	var vel := (dir + Vector3.UP * lift).normalized() * v
	var pos := from
	var space := get_world_3d().direct_space_state
	var travelled := 0.0
	var t_total := 0.0
	var step := 0.05  # seconds per segment
	var hit := {}
	while travelled < float(d.range):
		var nxt := pos + vel * step
		nxt.y -= 0.5 * GRAVITY * step * step
		var q := PhysicsRayQueryParameters3D.create(pos, nxt, 1 | 4, [player.get_rid()])
		hit = space.intersect_ray(q)
		if not hit.is_empty():
			var seg := pos.distance_to(hit.position)
			t_total += step * seg / maxf(pos.distance_to(nxt), 0.001)
			travelled += seg
			break
		travelled += pos.distance_to(nxt)
		t_total += step
		vel.y -= GRAVITY * step
		pos = nxt
	var end: Vector3 = pos if hit.is_empty() else hit.position
	if fx:
		fx.tracer(muzzle_pos, end)
	if hit.is_empty():
		return
	var fall := clampf((travelled - d.falloff_start) / (d.falloff_end - d.falloff_start), 0.0, 1.0)
	var lv := ammo_level()
	var dmg: float = d.damage * lerpf(1.0, d.falloff_min, fall) * Items.AMMO_DMG[clampi(lv, 1, 6) - 1]
	var collider: Object = hit.collider
	var hp: Vector3 = hit.position
	var hn: Vector3 = hit.normal
	var head_mult: float = d.head_mult
	var apply := func() -> void:
		if not is_instance_valid(collider) or player == null:
			return
		bullet_landed.emit(hp)
		if collider.has_method("take_hit"):
			var r: Dictionary = collider.take_hit(dmg, hp, dir, head_mult, player, lv)
			shots_hit += 1
			hit_confirmed.emit(r.head, r.killed)
			if fx:
				fx.blood(hp, -dir)
		elif fx:
			fx.impact(hp, hn, collider)
	if t_total < 0.03:
		apply.call()
	else:
		get_tree().create_timer(t_total).timeout.connect(apply)


func _spread_dir(basis: Basis, spread_deg: float) -> Vector3:
	var r := sqrt(randf()) * deg_to_rad(spread_deg) * 0.5
	var a := randf() * TAU
	var local := Vector3(sin(r) * cos(a), sin(r) * sin(a), -cos(r))
	return (basis * local).normalized()


func _animate(delta: float) -> void:
	var d := def()
	var node: Node3D = slot().node
	# sway follows look motion
	var look := Vector2(player.rotation.y, deg_to_rad(player.pitch))
	var dl := look - _last_look
	_last_look = look
	_sway = _sway.lerp(Vector2(clampf(dl.x * 4.0, -0.06, 0.06), clampf(dl.y * 4.0, -0.06, 0.06)), minf(1.0, 10.0 * delta))
	# kick spring, sub-stepped so a long frame can't make it explode
	var steps := ceili(delta / 0.008)
	var h := delta / steps
	for i in steps:
		_kick_vel += (-_kick * 220.0 - _kick_vel * 22.0) * h
		_kick += _kick_vel * h
	_land = move_toward(_land, 0.0, delta * 4.0)
	var pos: Vector3 = d.hip_pos.lerp(slot().ads_pos, ads)
	var rot := Vector3.ZERO
	pos += Vector3(_sway.x * 0.6, -_sway.y * 0.4, 0) * (1.0 - ads * 0.85)
	rot += Vector3(_sway.y, _sway.x, 0) * (1.0 - ads * 0.85)
	pos.z += _kick * 0.05
	rot.x += _kick * 0.08 * (1.0 - ads * 0.5)
	rot.z += _kick * 0.04 * _side_kick * (1.0 - ads * 0.7)
	pos.x += _kick * 0.006 * _side_kick
	if raise_left > 0.0:
		var rk := raise_left / float(d.get("sprint_to_fire", 0.18))
		pos += Vector3(-0.04, -0.04, 0.04) * rk
		rot += Vector3(-0.2, 0.45, 0.1) * rk
	pos.y -= _land * 0.04
	# breathing sway and strafe tilt
	var tt := Time.get_ticks_msec() * 0.001
	var breathe := 1.0 - ads * 0.75
	pos += Vector3(sin(tt * 1.1) * 0.003, sin(tt * 2.2) * 0.002, 0) * breathe
	rot += Vector3(sin(tt * 2.2) * 0.004, sin(tt * 1.1) * 0.006, 0) * breathe
	var lv := player.global_basis.inverse() * player.velocity
	rot.z += clampf(-lv.x * 0.025, -0.08, 0.08) * (1.0 - ads * 0.6)
	var hs := Vector2(player.velocity.x, player.velocity.z).length()
	var t := Time.get_ticks_msec() * 0.001
	var bob := clampf(hs / Player.SPRINT, 0.0, 1.0) * (1.0 - ads * 0.9)
	pos += Vector3(sin(t * 9.0) * 0.012, -absf(cos(t * 9.0)) * 0.012, 0) * bob
	if player.sprinting:
		pos += Vector3(-0.05, -0.05, 0.05)
		rot += Vector3(-0.25, 0.6, 0.15)
	if reload_left > 0.0:
		var p := 1.0 - reload_left / reload_total
		var dip := sin(clampf(p, 0.0, 1.0) * PI)
		pos += Vector3(-0.03, -0.07, 0.02) * dip
		rot += Vector3(0.35, 0.2, 0.55) * dip
		var mag: Node3D = slot().mag
		if mag:
			var off := 0.0
			if p > 0.15 and p < 0.5:
				off = -0.3 * smoothstep(0.15, 0.3, p)
			elif p >= 0.5 and p < 0.62:
				off = -0.3 * (1.0 - smoothstep(0.5, 0.62, p))
			mag.position = slot().mag_pos + Vector3(0, off, 0)
	var down := maxf(switch_left / SWITCH_TIME, 1.0 if lowered_left > 0.0 else 0.0)
	pos.y -= down * 0.3
	rot.x -= down * 0.6
	# pull back when facing a wall so the gun doesn't clip through it
	var cam := player.camera
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * 0.9, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var k := 1.0 - cam.global_position.distance_to(hit.position) / 0.9
		pos.z += k * 0.3
		rot.x += k * 0.5
	node.position = node.position.lerp(pos, minf(1.0, 20.0 * delta))
	node.rotation = node.rotation.lerp(rot, minf(1.0, 20.0 * delta))
	node.visible = not (has_scope() and ads > 0.92)
	_update_arms(node, d, delta)
	_update_shells(delta)
	# muzzle flash
	_flash_t -= delta
	var on := _flash_t > 0.0
	_flash_mesh.visible = on and node.visible
	_flash_light.light_energy = 3.0 if on else 0.0
	if on:
		_flash_light.global_position = slot().muzzle.global_position
