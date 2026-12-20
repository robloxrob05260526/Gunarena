extends Node
## Switches between the menu and a match.

var menu: Menu
var current: Match


func _ready() -> void:
	get_tree().root.content_scale_factor = 1.0
	if "--guntest" in OS.get_cmdline_user_args():
		var g: Node = load("res://tools/guntest.gd").new()
		add_child(g)
		return
	if "--dbg" in OS.get_cmdline_user_args():
		add_child(load("res://tools/_dbg.gd").new())
		return
	if "--hubtest" in OS.get_cmdline_user_args():
		add_child(load("res://tools/hubtest.gd").new())
		return
	if "--autotest" in OS.get_cmdline_user_args():
		var t: Node = load("res://tools/autotest.gd").new()
		add_child(t)
		return
	show_menu()


func show_menu() -> void:
	if current:
		current.queue_free()
		current = null
	menu = Menu.new()
	add_child(menu)
	menu.start_requested.connect(start_match)


func start_match() -> Match:
	if menu:
		menu.queue_free()
		menu = null
	current = Match.new()
	add_child(current)
	current.finished.connect(_on_finished)
	return current


func _on_finished(result: Dictionary) -> void:
	Game.record_result(result)
	show_menu()
