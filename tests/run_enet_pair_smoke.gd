extends SceneTree

const PORT := 18992
const TIMEOUT_MS := 10000

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty() or arguments[0] not in ["host", "client"]:
		push_error("ENET_PAIR_SMOKE: expected host or client")
		quit(2)
		return
	change_scene_to_file("res://scenes/test_scenes/tech_bench.tscn")
	await process_frame
	var manager := root.get_node("NetworkManager")
	manager.configure_steam(false)
	var error: Error
	if arguments[0] == "host":
		error = manager.host("", PORT)
	else:
		error = manager.join("127.0.0.1", PORT)
	if error != OK:
		push_error("ENET_PAIR_SMOKE: setup failed: %s" % error_string(error))
		quit(1)
		return

	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var players := current_scene.get_node("Game/Players").get_child_count()
		if players >= 2:
			for player in current_scene.get_node("Game/Players").get_children():
				if player.get_node("PlayerTag/Name").visible:
					push_error("ENET_PAIR_SMOKE_%s: ENet player tag is visible" % arguments[0].to_upper())
					quit(1)
					return
			if arguments[0] == "client":
				var local_player := current_scene.get_node_or_null("Game/Players/%d" % current_scene.multiplayer.get_unique_id())
				if local_player == null or not local_player.is_multiplayer_authority() or not local_player.camera.current:
					push_error("ENET_PAIR_SMOKE_CLIENT: local player lacks input/camera authority")
					quit(1)
					return
			if arguments[0] == "host":
				await create_timer(1.0).timeout
			print("ENET_PAIR_SMOKE_%s: PASS (%d players)" % [arguments[0].to_upper(), players])
			manager.disconnect_session()
			quit(0)
			return
	var player_names: Array[String] = []
	for player in current_scene.get_node("Game/Players").get_children():
		player_names.append("%s(authority=%d)" % [player.name, player.get_multiplayer_authority()])
	push_error("ENET_PAIR_SMOKE_%s: timed out waiting for replicated players: %s" % [arguments[0].to_upper(), player_names])
	manager.disconnect_session()
	quit(1)
