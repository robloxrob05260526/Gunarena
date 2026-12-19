extends Area3D
class_name Pickup
## Things the player picks up: intel (press interact), ammo and med kits (walk over).

signal collected(pickup: Pickup)

@export var kind := "ammo"   # intel | ammo | med | grenade
var prompt := ""
var _visual: Node3D
var _t := 0.0


func _ready() -> void:
	collision_layer = 8
	collision_mask = 2
	monitoring = true
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.6 if kind == "intel" else 0.8
	cs.shape = sh
	cs.position.y = 0.4
	add_child(cs)
	_visual = Assets.model("pickup_" + kind)
	if _visual == null:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.35, 0.12, 0.25) if kind == "intel" else Vector3(0.4, 0.25, 0.3)
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = {"intel": Color(0.9, 0.7, 0.2), "ammo": Color(0.35, 0.4, 0.25), "med": Color(0.85, 0.85, 0.85), "grenade": Color(0.25, 0.3, 0.2)}[kind]
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 0.6 if kind == "intel" else 0.15
		mi.material_override = m
		_visual = mi
	add_child(_visual)
	_visual.position.y = 0.3
	prompt = {"intel": "拾取情報", "ammo": "彈藥", "med": "醫療包", "grenade": "手榴彈"}[kind]
	if kind != "intel":
		body_entered.connect(_on_body)


func _process(delta: float) -> void:
	_t += delta
	_visual.rotation.y += delta * 1.2
	_visual.position.y = 0.3 + sin(_t * 2.5) * 0.05


func _on_body(b: Node) -> void:
	if b is Player and not b.dead:
		interact(b)


func interact(p: Player) -> void:
	var it := {}
	match kind:
		"ammo":
			it = Items.random_ammo(0, Items.DEF[p.weapons.guns[0].k].cal)
		"med":
			it = Items.make("band")
		"grenade":
			it = Items.make("gren")
	if not it.is_empty() and not Items.auto_place(p.pack, it):
		return
	Sfx.play("pickup", -4.0)
	collected.emit(self)
	queue_free()
