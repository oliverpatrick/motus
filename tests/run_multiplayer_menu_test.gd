extends SceneTree

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/ui/multiplayer_menu.tscn")
	if packed == null:
		push_error("multiplayer menu scene missing")
		quit(1)
		return
	var menu := packed.instantiate()
	root.add_child(menu)
	await process_frame
	menu.open()
	if not menu.visible or not menu.get_node("Layout/Tabs").is_tab_disabled(1):
		push_error("co-op/competitive tabs are wrong")
		quit(1)
		return
	quit()
