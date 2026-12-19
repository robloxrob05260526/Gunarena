extends CharacterBody3D
class_name Enemy
## AI soldier: patrols, notices the player by sight and sound, fights from
## cover, shares what it sees with its squad and searches when contact is lost.

signal killed(enemy: Enemy, headshot: bool)

enum S { PATROL, INVESTIGATE, COMBAT, COVER, SEARCH, DEAD }

const GRAVITY := 16.0
const EYE := 1.6

var state := S.PATROL
var hp := 100.0
var post := Vector3.ZERO
var post_radius := 8.0
var target: Player
var agent: NavigationAgent3D
var model: Node3D
var anim: AnimationPlayer
var anim_map := {}
var dead := false

var awareness := 0.0
var last_known := Vector3.ZERO
var has_los := false
var los_lost_t := 0.0
var think_t := 0.0
var fire_cd := 0.0
var burst_left := 0
var reaction := 0.0
var move_target := Vector3.ZERO
var wait_t := 0.0
var strafe_t := 0.0
var crouched := false
var dead_t := 0.0
var hurt_t := 0.0

# tuning (set from difficulty in setup())
var view_dist := 55.0
var view_fov := 120.0
var accuracy := 0.45
var damage := 11.0
var rpm := 540.0
var reaction_time := 0.55
var walk_speed := 1.8
var run_speed := 4.3

## gear: armour / helmet level and durability, bullet level, carried gun
var armor_lv := 0
var armor_dur := 0.0
var helmet_lv := 0
var helmet_dur := 0.0
var ammo_lv := 1
var gun_key := "k47"
var elite := false

## The rifle follows the right hand's position but always points where the
## soldier faces, so the pistol-style aim clips read as holding a rifle.
var _hand: BoneAttachment3D

static var _anim_lib: AnimationLibrary
static var _anim_lib_loaded := false

var _gun_model: Node3D
var _muzzle: Node3D
var _gun_flash: OmniLight3D
var _parts := {}
var _walk_phase := 0.0
var _q := PhysicsRayQueryParameters3D.new()


func setup(p_post: Vector3, radius: float, p_target: Player) -> void:
	post = p_post
	post_radius = radius
	target = p_target
	accuracy = Game.difficulty_value([0.2, 0.3, 0.42])
	damage = Game.difficulty_value([6.0, 8.0, 11.0])
	reaction_time = Game.difficulty_value([1.1, 0.8, 0.5])
	view_dist = Game.difficulty_value([38.0, 45.0, 55.0])
	hp = 100.0
	_roll_gear()


## Better armour and ammo on higher difficulty; a few elites carry top gear.
func _roll_gear() -> void:
	var base: float = Game.difficulty_value([0.6, 1.5, 2.4])
	elite = randf() < Game.difficulty_value([0.05, 0.1, 0.18])
	if elite:
		base += 1.5
	var cap: int = Game.difficulty_value([3, 4, 6])
	armor_lv = clampi(roundi(base + randf_range(-1.3, 1.3)), 0, cap)
	helmet_lv = clampi(roundi(base + randf_range(-1.5, 1.2)), 0, cap)
	ammo_lv = clampi(roundi(base + randf_range(-0.8, 0.8)), 1, cap)
	armor_dur = float(Items.DEF["a%d" % armor_lv].dur) if armor_lv > 0 else 0.0
	helmet_dur = float(Items.DEF["h%d" % helmet_lv].dur) if helmet_lv > 0 else 0.0
	gun_key = "k47" if randf() < 0.6 else "ar"
	if elite and randf() < 0.3:
		gun_key = "s98"


## What the soldier leaves behind: gun, its ammo, maybe the armour.
func drops() -> Array:
	var out := []
	var gun := Items.make(gun_key)
	var cal: String = Items.DEF[gun_key].cal
	gun.lm = randi_range(0, 20 if gun_key != "s98" else 4)
	gun.amT = ammo_lv
	out.append(gun)
	out.append(Items.make_ammo(cal, ammo_lv, randi_range(12, 40)))
	if armor_lv > 0 and randf() < 0.35:
		var a := Items.make("a%d" % armor_lv)
		a.dur = maxf(2.0, roundf(armor_dur))
		out.append(a)
	if helmet_lv > 0 and randf() < 0.3:
		var h := Items.make("h%d" % helmet_lv)
		h.dur = maxf(2.0, roundf(helmet_dur))
		out.append(h)
	return out


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(42)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.6
	agent.target_desired_distance = 0.8
	agent.radius = 0.45
	agent.height = 1.8
	agent.path_max_distance = 3.0
	add_child(agent)
	_build_model()
	_q.collision_mask = 1
	_q.exclude = [get_rid()]
	think_t = randf() * 0.2
	move_target = post
	wait_t = randf_range(0.5, 3.0)
	Game.noise_made.connect(_on_noise)


func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	var inst := Assets.model("soldier")
	var lib := Enemy.animation_library()
	if inst and lib:
		model.add_child(inst)
		inst.rotation.y = PI  # source faces +Z, gameplay forward is -Z
		anim = AnimationPlayer.new()
		inst.add_child(anim)
		anim.add_animation_library("", lib)
		_map_animations()
		_dress(inst)
		var skel: Skeleton3D = inst.find_child("GeneralSkeleton", true, false)
		var gun := Assets.model("tp_ar" if gun_key == "ar" else "tp_ak")
		if skel and gun:
			_hand = BoneAttachment3D.new()
			_hand.bone_name = "RightHand"
			skel.add_child(_hand)
			model.add_child(gun)
			gun.top_level = true
			_gun_model = gun
	else:
		if inst:
			inst.queue_free()
		_greybox_body()
	_muzzle = Marker3D.new()
	if _gun_model:
		_gun_model.add_child(_muzzle)
		_muzzle.position = Vector3.ZERO  # gun models have the muzzle at their origin
	else:
		_muzzle.position = Vector3(0.22, 1.42, -0.75)
		model.add_child(_muzzle)
	_gun_flash = OmniLight3D.new()
	_gun_flash.light_color = Color(1.0, 0.7, 0.4)
	_gun_flash.omni_range = 5.0
	_gun_flash.light_energy = 0.0
	_muzzle.add_child(_gun_flash)


func _greybox_body() -> void:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.3, 0.33, 0.26)
	cloth.roughness = 0.9
	var gear := StandardMaterial3D.new()
	gear.albedo_color = Color(0.15, 0.15, 0.14)
	var add := func(name: String, mesh: Mesh, pos: Vector3, mat: Material, parent: Node3D) -> Node3D:
		var pivot := Node3D.new()
		pivot.name = name
		pivot.position = pos
		parent.add_child(pivot)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		pivot.add_child(mi)
		_parts[name] = pivot
		return pivot
	var leg := CapsuleMesh.new()
	leg.radius = 0.1
	leg.height = 0.9
	var hips: Node3D = add.call("hips", null, Vector3(0, 0.92, 0), cloth, model)
	for side in [-1, 1]:
		var thigh: Node3D = add.call("leg_%d" % side, leg, Vector3(0.12 * side, 0, 0), cloth, hips)
		thigh.get_child(0).position.y = -0.45
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.22
	torso_mesh.height = 0.75
	var torso: Node3D = add.call("torso", torso_mesh, Vector3(0, 0.0, 0), cloth, hips)
	torso.get_child(0).position.y = 0.38
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.13
	head_mesh.height = 0.26
	add.call("head", head_mesh, Vector3(0, 0.88, 0), gear, torso)
	var gun := BoxMesh.new()
	gun.size = Vector3(0.06, 0.1, 0.75)
	add.call("gun", gun, Vector3(0.2, 0.5, -0.3), gear, torso)


## The soldier model already wears a full uniform and gear; tint it a little
## so squads do not look cloned.
func _dress(inst: Node3D) -> void:
	# the atlas is quite dark; lift it into olive / tan / urban grey kits
	var tints := [Color(1.7, 1.75, 1.35), Color(1.9, 1.7, 1.4), Color(1.6, 1.65, 1.75)]
	Assets.tint_model(inst, tints[randi() % tints.size()])


static func animation_library() -> AnimationLibrary:
	if not _anim_lib_loaded:
		_anim_lib_loaded = true
		var src := Assets.model("anim_library")
		if src:
			var ap: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
			if ap and ap.has_animation_library(""):
				_anim_lib = ap.get_animation_library("")
			src.free()
	return _anim_lib


func _map_animations() -> void:
	var names := anim.get_animation_list()
	var want := {
		"idle": ["Pistol_Idle", "Idle"], "aim": ["Pistol_Aim_Neutral"], "walk": ["Walk"], "run": ["Jog_Fwd", "Sprint"],
		"shoot": ["Pistol_Shoot"], "crouch": ["Crouch_Idle"], "crouch_move": ["Crouch_Fwd"],
		"death": ["Death01"], "hit": ["Hit_Chest"],
	}
	for key in want:
		for w in want[key]:
			for n in names:
				var ns := String(n)
				if ns == w or ns == w + "_Loop":
					anim_map[key] = n
					break
			if anim_map.has(key):
				break


func _play(key: String, blend := 0.2) -> void:
	if anim and anim_map.has(key) and anim.current_animation != anim_map[key]:
		anim.play(anim_map[key], blend)


# ---------------------------------------------------------------- damage
func take_hit(dmg: float, pos: Vector3, dir: Vector3, head_mult: float, attacker: Node, ammo := 0) -> Dictionary:
	if dead:
		return {"head": false, "killed": false}
	var head_y := global_position.y + (1.15 if crouched else 1.5)
	var head := pos.y > head_y
	var legs := not head and pos.y < global_position.y + (0.5 if crouched else 0.85)
	if head:
		dmg *= head_mult
	elif legs:
		dmg *= 0.75
	# armour only covers head (helmet) and torso; grenades (ammo 0) ignore it
	if ammo > 0 and not legs:
		var lv := helmet_lv if head else armor_lv
		var dur := helmet_dur if head else armor_dur
		if lv > 0 and dur > 0.0:
			var mx := float(Items.DEF[("h%d" if head else "a%d") % lv].dur)
			var r := Items.armor_hit(dmg, ammo, lv, dur, mx)
			dmg = r[0]
			if head:
				helmet_dur = maxf(0.0, helmet_dur - r[1])
			else:
				armor_dur = maxf(0.0, armor_dur - r[1])
	hp -= dmg
	hurt_t = 0.15
	fire_cd = maxf(fire_cd, 0.3)  # flinch: being hit delays return fire
	if attacker is Player:
		last_known = attacker.global_position
		awareness = 1.0
		if state != S.COMBAT and state != S.COVER:
			_enter_combat()
		elif state == S.COMBAT and randf() < 0.35:
			_seek_cover()
	if hp <= 0.0:
		_die(dir, head)
		return {"head": head, "killed": true}
	_play("hit", 0.05)
	return {"head": head, "killed": false}


func _die(dir: Vector3, head: bool) -> void:
	dead = true
	state = S.DEAD
	collision_layer = 0
	collision_mask = 1
	velocity = Vector3.ZERO
	_gun_flash.light_energy = 0.0
	get_tree().create_timer(0.7).timeout.connect(func(): if is_instance_valid(self): Sfx.play_at("bodyfall", global_position, -4.0, 1.0, 30.0))
	if anim and anim_map.has("death"):
		anim.play(anim_map.death, 0.1)
	else:
		var fall := dir
		fall.y = 0
		var axis := Vector3.UP.cross(fall.normalized()) if fall.length() > 0.01 else Vector3.RIGHT
		var local_axis := (global_basis.inverse() * axis).normalized()
		var t := create_tween()
		t.tween_property(model, "basis", Basis(local_axis, PI * 0.48), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	killed.emit(self, head)


# ---------------------------------------------------------------- perception
func _on_noise(pos: Vector3, radius: float) -> void:
	if dead or state == S.COMBAT or state == S.COVER:
		return
	if global_position.distance_to(pos) <= radius:
		last_known = pos + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		awareness = maxf(awareness, 0.6)
		state = S.INVESTIGATE
		_set_move(last_known)


func alert(pos: Vector3) -> void:
	if dead:
		return
	last_known = pos
	awareness = 1.0
	if state != S.COMBAT and state != S.COVER:
		_enter_combat()


func _see_player() -> bool:
	if target == null or target.dead:
		return false
	var eye := global_position + Vector3(0, 1.15 if crouched else EYE, 0)
	var aim := target.global_position + Vector3(0, target.chest_height(), 0)
	var to := aim - eye
	var dist := to.length()
	if dist > view_dist:
		return false
	var fwd := -model.global_basis.z
	fwd.y = 0
	var flat := Vector3(to.x, 0, to.z).normalized()
	var engaged := state == S.COMBAT or state == S.COVER
	if not engaged and dist > 4.0 and rad_to_deg(fwd.normalized().angle_to(flat)) > view_fov * 0.5:
		return false
	_q.from = eye
	_q.to = aim
	return get_world_3d().direct_space_state.intersect_ray(_q).is_empty()


# ---------------------------------------------------------------- brain
func _physics_process(delta: float) -> void:
	if dead:
		dead_t += delta
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
			move_and_slide()
		if dead_t > 40.0:
			queue_free()
		return
	hurt_t = maxf(0.0, hurt_t - delta)
	think_t -= delta
	if think_t <= 0.0:
		think_t = 0.15
		has_los = _see_player()
		if has_los:
			last_known = target.global_position
			los_lost_t = 0.0
			var dist := global_position.distance_to(target.global_position)
			var rate := (2.2 if dist < 15.0 else 1.0) * (0.5 if target.crouching else 1.0) * (1.5 if target.sprinting else 1.0)
			awareness = minf(1.0, awareness + 0.15 * rate * (60.0 / maxf(dist, 5.0)) * 0.2)
			if awareness >= 1.0 and state != S.COMBAT and state != S.COVER:
				_enter_combat()
		else:
			awareness = maxf(0.0, awareness - 0.01)
	match state:
		S.PATROL: _patrol(delta)
		S.INVESTIGATE: _investigate(delta)
		S.COMBAT: _combat(delta)
		S.COVER: _cover(delta)
		S.SEARCH: _search(delta)
	_animate(delta)


func _enter_combat() -> void:
	state = S.COMBAT
	reaction = reaction_time * randf_range(0.8, 1.3)
	strafe_t = randf_range(1.0, 2.5)
	# squad mates within 25 m join in
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and not e.dead and e.state != S.COMBAT and e.global_position.distance_to(global_position) < 25.0:
			e.alert(last_known)


func _patrol(delta: float) -> void:
	if wait_t > 0.0:
		wait_t -= delta
		_stop(delta)
		return
	if _arrived():
		wait_t = randf_range(2.0, 5.0)
		var r := Vector2.from_angle(randf() * TAU) * randf_range(1.0, post_radius)
		_set_move(post + Vector3(r.x, 0, r.y))
		return
	_walk(walk_speed, delta)


func _investigate(delta: float) -> void:
	if _arrived():
		state = S.SEARCH
		wait_t = randf_range(3.0, 5.0)
		return
	_walk(run_speed * 0.7, delta)


func _search(delta: float) -> void:
	wait_t -= delta
	_stop(delta)
	model.rotation.y += sin(Time.get_ticks_msec() * 0.0012) * delta * 1.2
	if wait_t <= 0.0:
		state = S.PATROL
		awareness = 0.3
		_set_move(post)


func _combat(delta: float) -> void:
	_face(last_known, delta, 8.0)
	if has_los:
		reaction -= delta
		if reaction <= 0.0:
			_shoot_logic(delta)
		strafe_t -= delta
		var dist := global_position.distance_to(target.global_position)
		if strafe_t <= 0.0:
			strafe_t = randf_range(1.5, 3.5)
			crouched = randf() < 0.35
			if dist > 35.0:
				_set_move(global_position.move_toward(target.global_position, 8.0))
			else:
				var side := global_basis.x if randf() < 0.5 else -global_basis.x
				_set_move(global_position + (target.global_position - global_position).normalized().cross(Vector3.UP) * randf_range(-4.0, 4.0) + side * 0.1)
		if _arrived():
			_stop(delta)
		else:
			crouched = false
			_walk(walk_speed * 1.4, delta, false)
	else:
		los_lost_t += delta
		crouched = false
		if los_lost_t > 2.5:
			state = S.INVESTIGATE
			_set_move(last_known)
		else:
			_stop(delta)


func _shoot_logic(delta: float) -> void:
	fire_cd -= delta
	if fire_cd > 0.0:
		return
	if burst_left <= 0:
		burst_left = randi_range(3, 6)
	_shoot()
	burst_left -= 1
	fire_cd = 60.0 / rpm
	if burst_left <= 0:
		fire_cd = randf_range(0.6, 1.4)


func _shoot() -> void:
	var muzzle := _muzzle.global_position
	var aim := target.global_position + Vector3(0, target.chest_height(), 0)
	var dist := muzzle.distance_to(aim)
	var hit_chance := accuracy - dist * 0.006 - Vector2(target.velocity.x, target.velocity.z).length() * 0.03
	if target.crouching:
		hit_chance -= 0.08
	if crouched:
		hit_chance += 0.05
	var hit := randf() < clampf(hit_chance, 0.04, 0.85)
	var end := aim
	if not hit:
		end += Vector3(randf_range(-1, 1), randf_range(-0.6, 1.0), randf_range(-1, 1)).normalized() * randf_range(0.6, 1.6)
	var dir := (end - muzzle).normalized()
	var q := PhysicsRayQueryParameters3D.create(muzzle, muzzle + dir * 200.0, 1 | 2, [get_rid()])
	var res := get_world_3d().direct_space_state.intersect_ray(q)
	var fx := Fx.get_fx(self)
	var stop := muzzle + dir * 200.0
	if not res.is_empty():
		stop = res.position
		if res.collider == target:
			target.take_damage(damage, global_position, randf() < 0.12, ammo_lv)
		elif fx:
			fx.impact(res.position, res.normal, res.collider)
	if fx:
		fx.tracer(muzzle, stop)
	# near miss: bullet passes close to the player's head
	if target and (res.is_empty() or res.collider != target):
		var head: Vector3 = target.global_position + Vector3(0, 1.6, 0)
		var t := clampf((head - muzzle).dot(dir), 0.0, muzzle.distance_to(stop))
		var closest := muzzle + dir * t
		if closest.distance_to(head) < 2.5:
			Sfx.play_at("whiz", closest, -2.0, randf_range(0.9, 1.1), 20.0)
	_gun_flash.light_energy = 2.5
	get_tree().create_timer(0.05).timeout.connect(func(): if is_instance_valid(_gun_flash): _gun_flash.light_energy = 0.0)
	Sfx.play_at("enemy_shot", muzzle, 0.0, 1.0, 160.0)
	_play("shoot", 0.05)


func _seek_cover() -> void:
	var best := Vector3.ZERO
	var best_d := INF
	var eye := target.global_position + Vector3(0, 1.5, 0)
	for i in 12:
		var ang := TAU * i / 12.0
		var cand := global_position + Vector3(cos(ang), 0, sin(ang)) * randf_range(3.0, 10.0)
		cand = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, cand)
		_q.from = cand + Vector3(0, 1.0, 0)
		_q.to = eye
		if not get_world_3d().direct_space_state.intersect_ray(_q).is_empty():
			var d := cand.distance_to(global_position)
			if d < best_d:
				best_d = d
				best = cand
	if best_d < INF:
		state = S.COVER
		wait_t = randf_range(1.5, 3.0)
		_set_move(best)


func _cover(delta: float) -> void:
	if not _arrived():
		crouched = false
		_walk(run_speed, delta, false)
		_face(last_known, delta, 4.0)
		return
	crouched = true
	_stop(delta)
	_face(last_known, delta, 6.0)
	wait_t -= delta
	if wait_t <= 0.0:
		crouched = false
		state = S.COMBAT
		reaction = 0.2


# ---------------------------------------------------------------- movement
func _set_move(p: Vector3) -> void:
	move_target = p
	agent.target_position = p


func _arrived() -> bool:
	return agent.is_navigation_finished() or global_position.distance_to(move_target) < 0.9


func _walk(speed: float, delta: float, face_path := true) -> void:
	var next := agent.get_next_path_position()
	var dir := next - global_position
	dir.y = 0
	if dir.length() > 0.05:
		dir = dir.normalized()
	velocity.x = lerpf(velocity.x, dir.x * speed, minf(1.0, 8.0 * delta))
	velocity.z = lerpf(velocity.z, dir.z * speed, minf(1.0, 8.0 * delta))
	_gravity(delta)
	move_and_slide()
	if face_path and dir.length() > 0.1:
		_face(global_position + dir, delta, 6.0)


func _stop(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
	_gravity(delta)
	move_and_slide()


func _gravity(delta: float) -> void:
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta


func _face(p: Vector3, delta: float, rate: float) -> void:
	var d := p - global_position
	d.y = 0
	if d.length() < 0.05:
		return
	var want := atan2(-d.x, -d.z)
	model.rotation.y = lerp_angle(model.rotation.y, want, minf(1.0, rate * delta))


func _update_gun() -> void:
	if _gun_model == null or _hand == null:
		return
	# third-person guns: muzzle at the origin, stock towards +Z, grip ~0.5 m back
	var b := model.global_basis.orthonormalized()
	if dead:
		b = _hand.global_basis.orthonormalized() * Basis(Vector3.RIGHT, -PI * 0.5)
	_gun_model.global_transform = Transform3D(b, _hand.global_position + b * Vector3(0, 0.07, -0.5))


func _process(_delta: float) -> void:
	_update_gun()


func _animate(delta: float) -> void:
	var hs := Vector2(velocity.x, velocity.z).length()
	if anim:
		var engaged := state == S.COMBAT or state == S.COVER
		var cur := anim.current_animation
		var one_shot: bool = anim.is_playing() and (cur == anim_map.get("shoot", "") or cur == anim_map.get("hit", ""))
		if crouched:
			_play("crouch_move" if hs > 0.3 else "crouch")
		elif hs > 3.0:
			_play("run")
		elif hs > 0.3:
			_play("walk")
		elif not one_shot:
			_play("aim" if engaged else "idle")
		return
	if _parts.is_empty():
		return
	_walk_phase += hs * delta * 3.2
	var swing := sin(_walk_phase) * clampf(hs / 3.0, 0.0, 1.0) * 0.6
	_parts["leg_-1"].rotation.x = swing
	_parts["leg_1"].rotation.x = -swing
	_parts.hips.position.y = lerpf(_parts.hips.position.y, 0.6 if crouched else 0.92, minf(1.0, 8.0 * delta))
	_parts.torso.rotation.x = -0.25 if hurt_t > 0.0 else 0.0
