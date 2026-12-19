extends RigidBody3D
class_name Grenade
## Frag grenade: bounces, explodes after a fuse, damages through line of sight.

const FUSE := 2.8
const RADIUS := 8.0
const MAX_DAMAGE := 160.0

var thrower: Node
var _t := 0.0
var _bounced := 0.0


func _ready() -> void:
	collision_layer = 16
	collision_mask = 1
	mass = 0.4
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.06
	cs.shape = sh
	add_child(cs)
	var inst := Assets.model("grenade")
	if inst:
		add_child(inst)
	else:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.06
		sm.height = 0.12
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.25, 0.18)
		mi.material_override = m
		add_child(mi)
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.35
	pm.friction = 0.8
	physics_material_override = pm
	body_entered.connect(func(_b):
		if _bounced <= 0.0:
			Sfx.play_at("grenade_bounce", global_position, -6.0)
			_bounced = 0.15)


func _physics_process(delta: float) -> void:
	_t += delta
	_bounced -= delta
	if _t >= FUSE:
		_explode()


func _explode() -> void:
	var pos := global_position
	var fx := Fx.get_fx(self)
	if fx:
		fx.explosion(pos)
	Game.make_noise(pos, 120.0)
	var space := get_world_3d().direct_space_state
	var targets: Array = get_tree().get_nodes_in_group("enemies")
	var player := get_tree().get_first_node_in_group("player")
	if player:
		targets.append(player)
	for t in targets:
		if t.dead:
			continue
		var tp: Vector3 = t.global_position + Vector3(0, 1.0, 0)
		var d := pos.distance_to(tp)
		if d > RADIUS:
			continue
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 0.2, 0), tp, 1)
		if not space.intersect_ray(q).is_empty():
			continue
		var dmg := MAX_DAMAGE * pow(1.0 - d / RADIUS, 1.4)
		if t is Enemy:
			var r: Dictionary = t.take_hit(dmg, tp, (tp - pos).normalized(), 1.0, thrower)
			if thrower is Player and r.killed:
				thrower.weapons.hit_confirmed.emit(false, true)
		elif t is Player:
			t.take_damage(dmg * 0.6, pos)
	if player and player.global_position.distance_to(pos) < 25.0:
		player.shake = 1.0
	queue_free()
