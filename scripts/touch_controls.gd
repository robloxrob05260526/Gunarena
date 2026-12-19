extends CanvasLayer
class_name TouchControls
## Phone controls in the style of mobile shooters:
## floating move stick on the left (push to the top edge to sprint; firing
## always wins over sprinting, so you can shoot while moving),
## drag anywhere on the right to look, fire buttons on both sides that also
## turn the camera while held, and action buttons around the right thumb.

var player: Player
var match_ref: Match
var pad: Control

const STICK_R := 110.0
const SPRINT_PUSH := 1.25

# button id -> {pos (fraction of screen from bottom-right / left), r, label}
var buttons := {}
var _touches := {}       # index -> {role, start, last, id}
var _stick_center := Vector2.ZERO
var _stick_vec := Vector2.ZERO
var _stick_active := false
var _pressed := {}       # button id -> true while held


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_PAUSABLE
	pad = Control.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_pad)
	add_child(pad)


func _layout() -> void:
	var s := pad.size
	var br := func(x: float, y: float) -> Vector2: return Vector2(s.x - x, s.y - y)
	buttons = {
		"fire": {"pos": br.call(190, 250), "r": 92.0, "label": "開火"},
		"aim": {"pos": br.call(360, 140), "r": 58.0, "label": "瞄準"},
		"jump": {"pos": br.call(110, 110), "r": 56.0, "label": "跳"},
		"crouch": {"pos": br.call(110, 440), "r": 52.0, "label": "蹲"},
		"reload": {"pos": br.call(330, 360), "r": 50.0, "label": "換彈"},
		"grenade": {"pos": br.call(470, 250), "r": 46.0, "label": "手雷"},
		"heal": {"pos": br.call(500, 110), "r": 46.0, "label": "治療"},
		"bag": {"pos": Vector2(s.x * 0.5 - 125, s.y - 62), "r": 40.0, "label": "背包"},
		"swap": {"pos": Vector2(s.x * 0.5, s.y - 70), "r": 54.0, "label": "換槍"},
		"mode": {"pos": Vector2(s.x * 0.5 + 125, s.y - 62), "r": 40.0, "label": "模式"},
		"lean_l": {"pos": Vector2(90, s.y * 0.27), "r": 42.0, "label": "左探"},
		"lean_r": {"pos": Vector2(210, s.y * 0.27), "r": 42.0, "label": "右探"},
		"pause": {"pos": Vector2(s.x - 70, 70), "r": 40.0, "label": "Ⅱ"},
	}
	if Game.settings.left_fire_button:
		buttons["fire_l"] = {"pos": Vector2(170, s.y * 0.38), "r": 62.0, "label": "開火"}
	if player.interact_target and is_instance_valid(player.interact_target):
		var lbl: String = player.interact_target.prompt
		buttons["interact"] = {"pos": Vector2(s.x * 0.62, s.y * 0.58), "r": 64.0, "label": lbl.substr(0, 2) if lbl.length() > 4 else lbl}


func release_all() -> void:
	for i in _touches.keys():
		_touch_up(i)
	_touches.clear()


func _input(event: InputEvent) -> void:
	if player == null or player.dead or not visible:
		return
	if event is InputEventScreenTouch:
		var pos := _local(event.position)
		if event.pressed:
			_touch_down(event.index, pos)
		else:
			_touch_up(event.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_touch_move(event.index, _local(event.position))
		get_viewport().set_input_as_handled()


func _local(p: Vector2) -> Vector2:
	return pad.get_global_transform_with_canvas().affine_inverse() * p


func _touch_down(i: int, pos: Vector2) -> void:
	var hit := _button_at(pos)
	if hit != "":
		_touches[i] = {"role": "button", "id": hit, "last": pos}
		_press(hit, true)
		return
	if pos.x < pad.size.x * 0.42 and pos.y > pad.size.y * 0.3:
		_touches[i] = {"role": "stick", "last": pos}
		_stick_center = pos
		_stick_vec = Vector2.ZERO
		_stick_active = true
		return
	_touches[i] = {"role": "look", "last": pos}


func _touch_move(i: int, pos: Vector2) -> void:
	if not _touches.has(i):
		return
	var t: Dictionary = _touches[i]
	var d: Vector2 = pos - t.last
	t.last = pos
	match t.role:
		"stick":
			var v := (pos - _stick_center) / STICK_R
			_stick_vec = v
			# drag the base along if the thumb wanders far
			if v.length() > 1.6:
				_stick_center = pos - v.normalized() * STICK_R * 1.6
		"look":
			_look(d)
		"button":
			if t.id == "fire" or t.id == "fire_l":
				_look(d)


func _look(d: Vector2) -> void:
	# response curve: slow swipes stay precise, fast flicks turn further
	var gain := 1.0 + clampf((d.length() - 3.0) / 35.0, 0.0, 1.0) * 0.8
	player.look_delta += d * gain * Game.settings.touch_sensitivity * player.aim_sens_mult()


func _touch_up(i: int) -> void:
	if not _touches.has(i):
		return
	var t: Dictionary = _touches[i]
	if t.role == "stick":
		_stick_active = false
		_stick_vec = Vector2.ZERO
	elif t.role == "button":
		_press(t.id, false)
	_touches.erase(i)


func _press(id: String, down: bool) -> void:
	_pressed[id] = down
	match id:
		"fire", "fire_l":
			player.touch_fire = _pressed.get("fire", false) or _pressed.get("fire_l", false)
		"aim":
			if down:
				player.touch_aim = not player.touch_aim
		"jump":
			if down:
				player.jump()
		"crouch":
			if down:
				player.toggle_crouch()
		"reload":
			if down:
				player.weapons.reload()
		"grenade":
			if down:
				player.throw_grenade()
		"heal":
			if down:
				player.start_heal()
		"swap":
			if down:
				player.weapons.next_weapon()
		"mode":
			if down:
				player.weapons.toggle_mode()
		"lean_l", "lean_r":
			# tap to lean, tap again (or the other side) to stand straight
			if down:
				var want := -1.0 if id == "lean_l" else 1.0
				player.touch_lean = 0.0 if player.touch_lean == want else want
		"interact":
			if down:
				player.interact()
		"bag":
			if down:
				match_ref.open_inventory()
		"pause":
			if down:
				match_ref.set_paused(true)


func _button_at(pos: Vector2) -> String:
	var best := ""
	var best_d := INF
	for id in buttons:
		var b: Dictionary = buttons[id]
		var d := pos.distance_to(b.pos)
		if d < b.r * 1.25 and d < best_d:
			best = id
			best_d = d
	return best


func _process(_delta: float) -> void:
	if player == null:
		return
	_layout()
	var v := _stick_vec
	player.touch_sprint = _stick_active and v.y < -SPRINT_PUSH and absf(v.x) < 0.7
	player.touch_move = v.limit_length(1.0) if _stick_active else Vector2.ZERO
	pad.queue_redraw()


func _draw_pad() -> void:
	if player == null or player.dead:
		return
	var font := pad.get_theme_default_font()
	# stick
	var base := _stick_center if _stick_active else Vector2(230, pad.size.y - 230)
	pad.draw_circle(base, STICK_R, Color(1, 1, 1, 0.08))
	pad.draw_arc(base, STICK_R, 0, TAU, 48, Color(1, 1, 1, 0.3), 3.0)
	var knob := base + _stick_vec.limit_length(1.0) * STICK_R
	pad.draw_circle(knob, 46, Color(1, 1, 1, 0.35 if _stick_active else 0.2))
	if player.touch_sprint:
		pad.draw_string(font, base + Vector2(-40, -STICK_R - 24), "衝刺", HORIZONTAL_ALIGNMENT_CENTER, 80, 26, UiKit.ACCENT)
	for id in buttons:
		var b: Dictionary = buttons[id]
		var held: bool = _pressed.get(id, false) or (id == "aim" and player.touch_aim) \
			or (id == "lean_l" and player.touch_lean < 0.0) or (id == "lean_r" and player.touch_lean > 0.0)
		var fill := Color(UiKit.ACCENT, 0.55) if held else Color(0, 0, 0, 0.32)
		if id.begins_with("fire"):
			fill = Color(0.85, 0.25, 0.2, 0.7 if held else 0.42)
		pad.draw_circle(b.pos, b.r, fill)
		pad.draw_arc(b.pos, b.r, 0, TAU, 48, Color(1, 1, 1, 0.45), 2.5)
		var label: String = b.label
		if id == "swap":
			label = player.weapons.def().name.split(" ")[0]
		elif id == "mode":
			label = player.weapons.mode_name()
		var fs := 26 if b.r > 50 else 22
		pad.draw_string(font, b.pos + Vector2(-b.r, fs * 0.35), label, HORIZONTAL_ALIGNMENT_CENTER, b.r * 2.0, fs, Color(1, 1, 1, 0.92))
