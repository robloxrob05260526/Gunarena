extends Node
func _ready():
	var menu := Menu.new()
	get_parent().add_child(menu)
	menu._pages.deploy.visible = false
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/op_test.jpg", 0.9)
	get_tree().quit()
