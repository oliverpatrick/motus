extends SceneTree

func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/ui/pause_menu.tscn")
	if scene == null:
		push_error("pause menu scene missing")
		quit(1)
		return
	var menu := scene.instantiate()
	root.add_child(menu)
	await process_frame
	menu.open()
	if not menu.visible or not paused or not menu.has_node("OptionsMenu"):
		push_error("pause/options composition failed")
		quit(1)
		return
	menu.close()
	quit(0 if not paused else 1)
