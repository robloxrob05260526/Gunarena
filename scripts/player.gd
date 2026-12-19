extends CharacterBody3D
class_name Player
## First-person player: movement, look, stance, health, interaction.
## Reads keyboard/mouse/gamepad directly and touch input from TouchControls.

signal damaged(screen_angle: float, amount: float)
signal died
signal healed
signal loot_taken(items: Array)

const BACKPACK_SLOTS := 10

const WALK := 4.4
const SPRINT := 6.8
const CROUCH := 2.2
const ACCEL := 11.0
const AIR_ACCEL := 2.5
const JUMP_V := 4.6
const GRAVITY := 16.0
const STAND_EYE := 1.62
const CROUCH_EYE := 1.0
const HEAL_TIME := 2.4
const HEAL_AMOUNT := 45.0

var hp := 100.0
var armor := 60.0
var heals := 3
var grenades := 2
var stamina := 100.0
var dead := false

var head: Node3D
var lean_pivot: Node3D
var camera: Camera3D
var weapons: WeaponManager

var pitch := 0.0
var crouching := false
var crouch_t := 0.0
var lean := 0.0
var sprinting := false
var healing := 0.0
var recoil_accum := 0.0          # vertical kick not yet pulled down or recovered
var recoil_accum_h := 0.0
var _recoil_pending := Vector2.ZERO  # kick still being applied (x yaw, y pitch)
var _recover_wait := 0.0
var shake := 0.0
var interact_target: Node = null
var backpack: Array = []
var searching: Lootable = null
var search_left := 0.0
var search_total := 1.0

# aim assist
var assist_target = null
var _assist_scan := 0.0
var _prev_ads := 0.0
var _snap_left := 0.0

# camera punch from recoil (visual only, returns to centre)
var punch := Vector2.ZERO
var _punch_vel := Vector2.ZERO

# touch input, written by TouchControls
var touch_move := Vector2.ZERO
var touch_sprint := false
var touch_fire := false
var touch_aim := false
var touch_lean := 0.0
var look_delta := Vector2.ZERO  # degrees, consumed every frame

var _bob := 0.0
var _step_acc := 0.0
var _was_on_floor := true
var _shape: CapsuleShape3D
var _col: CollisionShape3D
var _ray_params := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(42)
	floor_snap_length = 0.4
	_col = CollisionShape3D.new()
	_shape = CapsuleShape3D.new()
	_shape.radius = 0.35
	_shape.height = 1.8
	_col.shape = _shape
	_col.position.y = 0.9
	add_child(_col)
	head = Node3D.new()
	head.position.y = STAND_EYE
	add_child(head)
	lean_pivot = Node3D.new()
	head.add_child(lean_pivot)
	camera = Camera3D.new()
	camera.near = 0.03
	camera.far = 600.0
	camera.fov = Game.settings.fov
	camera.current = true
	lean_pivot.add_child(camera)
	weapons = WeaponManager.new()
	weapons.player = self
	camera.add_child(weapons)
	_ray_params.exclude = [get_rid()]
	if not Game.is_touch:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = Game.settings.look_sensitivity * aim_sens_mult()
		look_delta += event.relative * s
	elif event.is_action_pressed("crouch"):
		toggle_crouch()
	elif event.is_action_pressed("jump"):
		jump()
	elif event.is_action_pressed("interact"):
		interact()
	elif event.is_action_pressed("heal"):
		start_heal()
	elif event.is_action_pressed("grenade"):
		throw_grenade()


func aim_sens_mult() -> float:
	return lerpf(1.0, Game.settings.aim_sensitivity_mult * (0.5 if weapons and weapons.has_scope() else 1.0), weapons.ads if weapons else 0.0)


func chest_height() -> float:
	return lerpf(1.3, 0.85, crouch_t)


func eye_position() -> Vector3:
	return camera.global_position


func is_aiming() -> bool:
	return Input.is_action_pressed("aim") or touch_aim


func is_firing() -> bool:
	return Input.is_action_pressed("fire") or touch_fire


func _physics_process(delta: float) -> void:
	if dead:
		velocity.y -= GRAVITY * delta
		velocity.x = move_toward(velocity.x, 0, 10 * delta)
		velocity.z = move_toward(velocity.z, 0, 10 * delta)
		move_and_slide()
		return
	_look(delta)
	_move(delta)
	_stance(delta)
	_update_interact()
	_update_search(delta)
	if healing > 0.0:
		healing -= delta
		if healing <= 0.0:
			hp = minf(100.0, hp + HEAL_AMOUNT)
			heals -= 1
			healed.emit()


func _look(delta: float) -> void:
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if joy.length() > 0.15:
		var j := joy * (joy.length() - 0.15) / 0.85
		look_delta += j * 220.0 * delta * aim_sens_mult()
	var d := look_delta
	look_delta = Vector2.ZERO
	if Game.settings.invert_y:
		d.y = -d.y
	var assist_on: bool = Game.settings.aim_assist and (Game.is_touch or joy.length() > 0.15 or Input.get_connected_joypads().size() > 0)
	if assist_on:
		_update_assist(delta)
		if assist_target:
			var off := _angle_to(assist_target)
			var max_a := _assist_angle()
			var closeness := clampf(1.0 - off.length() / max_a, 0.0, 1.0)
			# friction: the view slows down while the crosshair crosses a target
			d *= lerpf(1.0, 0.45, closeness)
			# magnetism: gently follow a target while the player is moving, aiming or firing
			var moving := velocity.length() > 0.5 or d.length() > 0.01 or is_firing()
			if moving:
				var pull := off.normalized() * minf(off.length(), (4.0 + 10.0 * weapons.ads) * closeness * delta)
				d += pull
			# aim-down-sights snap toward a nearby target
			if weapons.ads > 0.05 and _prev_ads <= 0.05 and off.length() < 9.0:
				_snap_left = 0.18
			if _snap_left > 0.0:
				_snap_left -= delta
				var k := minf(1.0, delta / 0.18)
				d += off * 0.75 * k
	_prev_ads = weapons.ads
	rotate_y(deg_to_rad(-d.x))
	pitch = clampf(pitch - d.y, -88.0, 88.0)
	# pulling down against recoil cancels pending recovery
	if d.y > 0.0:
		recoil_accum = maxf(0.0, recoil_accum - d.y)
	if d.x != 0.0 and signf(d.x) != signf(recoil_accum_h):
		recoil_accum_h = move_toward(recoil_accum_h, 0.0, absf(d.x))
	# kick is spread over a few frames so it reads as a snap, not a teleport
	if _recoil_pending.length() > 0.0001:
		var k := 1.0 - exp(-delta * 40.0)
		var step := _recoil_pending * k
		_recoil_pending -= step
		pitch = clampf(pitch + step.y, -88.0, 88.0)
		rotate_y(deg_to_rad(-step.x))
	# after the trigger is released the sights drift back to where the burst began
	_recover_wait -= delta
	if not weapons.firing_now and _recover_wait <= 0.0:
		var rate := weapons.recover_rate()
		if recoil_accum > 0.0:
			var r := minf(recoil_accum, (recoil_accum * rate + 0.8) * delta)
			recoil_accum -= r
			pitch -= r
		if absf(recoil_accum_h) > 0.0:
			var rh := minf(absf(recoil_accum_h), (absf(recoil_accum_h) * rate * 0.7 + 0.3) * delta) * signf(recoil_accum_h)
			recoil_accum_h -= rh
			rotate_y(deg_to_rad(rh))
	# visual punch spring
	var steps := ceili(delta / 0.008)
	var h := delta / steps
	for i in steps:
		_punch_vel += (-punch * 260.0 - _punch_vel * 20.0) * h
		punch += _punch_vel * h
	head.rotation_degrees.x = pitch + punch.y
	head.rotation_degrees.y = punch.x


func _assist_angle() -> float:
	return lerpf(6.0, 4.0, weapons.ads)


## Angular offset (degrees, x = yaw right, y = pitch down) from the crosshair to a target's chest.
func _angle_to(t) -> Vector2:
	var aim_pt: Vector3 = t.global_position + Vector3(0, 1.25 if not t.crouched else 0.85, 0)
	var local: Vector3 = camera.global_basis.inverse() * (aim_pt - camera.global_position)
	if local.z >= 0.0:
		return Vector2(180, 180)
	var yaw := rad_to_deg(atan2(local.x, -local.z))
	var pit := rad_to_deg(atan2(-local.y, -local.z))
	return Vector2(yaw, pit)


func _update_assist(delta: float) -> void:
	_assist_scan -= delta
	if _assist_scan > 0.0 and is_instance_valid(assist_target) and not assist_target.dead:
		return
	_assist_scan = 0.1
	assist_target = null
	var best := INF
	var max_a := _assist_angle() * 1.6
	var space := get_world_3d().direct_space_state
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.dead:
			continue
		var dist := global_position.distance_to(e.global_position)
		if dist > 80.0:
			continue
		var off := _angle_to(e)
		var a := off.length()
		if a > max_a or a >= best:
			continue
		var q := PhysicsRayQueryParameters3D.create(camera.global_position, e.global_position + Vector3(0, 1.3, 0), 1, [get_rid()])
		if not space.intersect_ray(q).is_empty():
			continue
		best = a
		assist_target = e


## v = degrees up, h = degrees right.
func add_recoil(v: float, h: float) -> void:
	_recoil_pending += Vector2(h, v)
	recoil_accum += v
	recoil_accum_h += h
	_recover_wait = 0.09
	_punch_vel += Vector2(randf_range(-0.6, 0.6) * v, v * 1.4) * 22.0


func _move(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if joy.length() > 0.15:
		input = joy
	if touch_move.length() > 0.05:
		input = touch_move
	input = input.limit_length(1.0)
	var want_sprint := (Input.is_action_pressed("sprint") or touch_sprint) and input.y < -0.5 and not is_aiming() and not is_firing() and healing <= 0.0
	if want_sprint and crouching:
		toggle_crouch()
	sprinting = want_sprint and stamina > 1.0 and is_on_floor()
	stamina = clampf(stamina + (-22.0 if sprinting else 14.0) * delta, 0.0, 100.0)
	var speed := WALK
	if sprinting:
		speed = SPRINT
	elif crouching:
		speed = CROUCH
	speed *= lerpf(1.0, 0.72, weapons.ads) * weapons.move_mult()
	if weapons.firing_now:
		speed *= 0.88
	if healing > 0.0:
		speed *= 0.5
	var dir := (global_basis * Vector3(input.x, 0, input.y))
	dir.y = 0
	var target := dir * speed
	var a := ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = lerpf(velocity.x, target.x, minf(1.0, a * delta))
	velocity.z = lerpf(velocity.z, target.z, minf(1.0, a * delta))
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	var hs := Vector2(velocity.x, velocity.z).length()
	if is_on_floor():
		if not _was_on_floor:
			Sfx.play("land", -6.0)
			weapons.land_kick()
		_step_acc += hs * delta
		var stride := 2.6 if sprinting else 2.0
		if _step_acc > stride and hs > 0.5:
			_step_acc = 0.0
			Sfx.play("step_metal" if _on_metal() else "step", -12.0 if crouching else (-4.0 if sprinting else -8.0))
			if not crouching:
				Game.make_noise(global_position, 22.0 if sprinting else 12.0)
		_bob += hs * delta * (1.15 if sprinting else 1.6)
	_was_on_floor = is_on_floor()
	# camera bob, lean, shake
	var bob_amt := clampf(hs / SPRINT, 0.0, 1.0) * (1.0 - weapons.ads * 0.8)
	var lean_in := Input.get_axis("lean_left", "lean_right")
	if lean_in == 0.0:
		lean_in = touch_lean
	if lean_in != 0.0 and _lean_blocked(lean_in):
		lean_in = 0.0
	lean = lerpf(lean, lean_in, minf(1.0, 10.0 * delta))
	shake = maxf(0.0, shake - delta * 2.5)
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.04
	lean_pivot.position = Vector3(lean * 0.4 + sin(_bob * PI) * 0.025 * bob_amt, absf(cos(_bob * PI)) * 0.035 * bob_amt, 0) + sh
	lean_pivot.rotation.z = -lean * 0.2
	var fov_target: float = Game.settings.fov * lerpf(1.0, weapons.ads_fov_mult(), weapons.ads) * (1.06 if sprinting else 1.0)
	camera.fov = lerpf(camera.fov, fov_target, minf(1.0, 14.0 * delta))


func _on_metal() -> bool:
	_ray_params.from = global_position + Vector3(0, 0.3, 0)
	_ray_params.to = global_position + Vector3(0, -0.4, 0)
	_ray_params.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(_ray_params)
	if hit.is_empty() or not hit.collider is Node or (hit.collider as Node).get_child_count() == 0:
		return false
	var mi = (hit.collider as Node).get_child(0)
	if not (mi is MeshInstance3D and mi.material_override is StandardMaterial3D):
		return false
	var tex: Texture2D = (mi.material_override as StandardMaterial3D).albedo_texture
	return tex != null and "metal" in tex.resource_path


func _lean_blocked(side: float) -> bool:
	var from := head.global_position
	_ray_params.from = from
	_ray_params.to = from + global_basis.x * side * 0.8
	_ray_params.collision_mask = 1
	return not get_world_3d().direct_space_state.intersect_ray(_ray_params).is_empty()


func _stance(delta: float) -> void:
	crouch_t = move_toward(crouch_t, 1.0 if crouching else 0.0, delta * 6.0)
	head.position.y = lerpf(STAND_EYE, CROUCH_EYE, crouch_t)
	_shape.height = lerpf(1.8, 1.2, crouch_t)
	_col.position.y = _shape.height * 0.5


func toggle_crouch() -> void:
	if crouching:
		# stand only if there is head room
		_ray_params.from = global_position + Vector3(0, 1.0, 0)
		_ray_params.to = global_position + Vector3(0, 1.9, 0)
		_ray_params.collision_mask = 1
		if not get_world_3d().direct_space_state.intersect_ray(_ray_params).is_empty():
			return
	crouching = not crouching


func jump() -> void:
	if dead or not is_on_floor():
		return
	if crouching:
		toggle_crouch()
		return
	velocity.y = JUMP_V
	stamina = maxf(0.0, stamina - 8.0)


func _update_interact() -> void:
	var from := camera.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * 2.6, 1 | 8, [get_rid()])
	q.collide_with_areas = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	interact_target = null
	if not hit.is_empty() and hit.collider.has_method("interact"):
		interact_target = hit.collider


func interact() -> void:
	if interact_target and is_instance_valid(interact_target):
		interact_target.interact(self)


func start_search(l: Lootable) -> void:
	if healing > 0.0 or dead:
		return
	searching = l
	search_total = l.search_time
	search_left = l.search_time
	weapons.lower_for(l.search_time)
	Sfx.play("mag_out", -8.0)


func _update_search(delta: float) -> void:
	if searching == null:
		return
	if not is_instance_valid(searching) or global_position.distance_to(searching.global_position) > 3.0 or is_firing():
		searching = null
		weapons.lowered_left = 0.0
		return
	search_left -= delta
	if search_left <= 0.0:
		var got := searching.finish_search(self)
		searching = null
		if got.size() > 0:
			Sfx.play("pickup", -4.0)
		loot_taken.emit(got)


func backpack_value() -> int:
	var v := 0
	for it in backpack:
		v += it.value
	return v


func start_heal() -> void:
	if heals <= 0 or hp >= 100.0 or healing > 0.0 or dead:
		return
	healing = HEAL_TIME
	weapons.lower_for(HEAL_TIME)
	Sfx.play("heal", -4.0)


func throw_grenade() -> void:
	if grenades <= 0 or dead or healing > 0.0:
		return
	grenades -= 1
	Sfx.play("grenade_pin", -4.0)
	weapons.lower_for(0.6)
	var g := Grenade.new()
	g.thrower = self
	get_parent().add_child(g)
	var fwd := -camera.global_basis.z
	g.global_position = camera.global_position + fwd * 0.6 + Vector3(0, -0.1, 0)
	g.linear_velocity = fwd * 17.0 + Vector3(0, 3.5, 0) + velocity * 0.5


func take_damage(amount: float, source: Vector3) -> void:
	if dead or Game.god_mode:
		return
	if armor > 0.0:
		var absorbed := minf(armor, amount * 0.5)
		armor -= absorbed
		amount -= absorbed
	hp -= amount
	shake = minf(1.0, shake + amount / 30.0)
	healing = 0.0
	searching = null
	_punch_vel += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * minf(amount, 30.0) * 3.0
	Sfx.play("hurt", -6.0)
	var to_src := source - global_position
	var local := global_basis.inverse() * to_src
	damaged.emit(atan2(local.x, -local.z), amount)
	if hp <= 0.0:
		hp = 0.0
		die()


func die() -> void:
	dead = true
	weapons.visible = false
	var t := create_tween()
	t.tween_property(head, "position:y", 0.3, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(lean_pivot, "rotation:z", 1.2, 0.6)
	died.emit()


func add_ammo_all(mags: int) -> void:
	weapons.add_reserve(mags)
