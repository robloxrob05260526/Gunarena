@tool
extends EditorScenePostImport
## Keeps only the animations the AI soldiers use, so the exported game does
## not carry the whole 100+ clip library.

const KEEP := ["Idle", "Pistol_Idle", "Pistol_Aim_Neutral", "Walk", "Jog_Fwd", "Sprint", "Pistol_Shoot",
	"Crouch_Idle", "Crouch_Fwd", "Death01", "Hit_Chest"]


func _post_import(scene: Node) -> Object:
	for ap in scene.find_children("*", "AnimationPlayer", true, false):
		for lib_name in ap.get_animation_library_list():
			var lib: AnimationLibrary = ap.get_animation_library(lib_name)
			for a in lib.get_animation_list():
				var base := String(a).trim_suffix("_Loop")
				if not base in KEEP:
					lib.remove_animation(a)
	# the mannequin mesh is never shown: drop it
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		mi.get_parent().remove_child(mi)
		mi.free()
	return scene
