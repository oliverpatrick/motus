extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	change_scene_to_file("res://scenes/1-third_person_character.tscn")
	await process_frame
	var manager := root.get_node("NetworkManager")
	manager.configure_steam(false)
	var error: Error = manager.host("", 18991)
	if error != OK:
		push_error("ENET_HOST_SMOKE: host failed: %s" % error_string(error))
		quit(1)
		return
	await process_frame
	var player := current_scene.get_node_or_null("Game/Players/1")
	if player == null or player.get_multiplayer_authority() != 1:
		push_error("ENET_HOST_SMOKE: authoritative server player missing")
		quit(1)
		return
	print("ENET_HOST_SMOKE: PASS")
	manager.disconnect_session()
	quit(0)
