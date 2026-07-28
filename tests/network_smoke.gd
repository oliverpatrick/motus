extends Node

const MANAGER_SCRIPT := preload("res://autoloads/network-manager.gd")

var _failures := 0

func run_all() -> int:
	await _test_transport_falls_back_to_enet()
	await _test_server_spawn_assigns_peer_authority()
	await _test_replicated_player_restores_peer_authority()
	await _test_player_tag_visibility()
	await _test_connection_ui_exposes_explicit_actions()
	return _failures

func _test_transport_falls_back_to_enet() -> void:
	var manager := MANAGER_SCRIPT.new()
	add_child(manager)
	manager.configure_steam(true)
	_check(manager.get("active_transport") == &"enet", "Steam failure selects ENet")
	_check(manager.has_signal("transport_changed"), "manager exposes transport_changed")
	_check(manager.has_signal("lobbies_found"), "manager exposes Steam lobby results")
	_check(manager.has_method("request_friend_lobbies"), "manager can request friend lobbies")
	manager.disconnect_session()
	_check(manager.multiplayer.multiplayer_peer is OfflineMultiplayerPeer, "disconnect restores offline peer")
	manager.queue_free()
	await get_tree().process_frame

func _test_server_spawn_assigns_peer_authority() -> void:
	var packed := load("res://scenes/test_scenes/tech_bench.tscn") as PackedScene
	_check(packed != null, "third-person game scene loads")
	if packed == null:
		return
	var scene := packed.instantiate()
	add_child(scene)
	var game := scene.get_node("Game")
	game.call("_spawn_player", 42)
	var player := game.get_node_or_null("Players/42")
	_check(player != null, "server spawn creates peer-named player")
	if player != null:
		_check(player.get_multiplayer_authority() == 42, "spawned player receives peer authority")
		var camera := player.get_node("CameraPivot/SpringArmTarget/Camera") as Camera3D
		_check(not camera.current, "remote player's camera stays inactive")
		var target: Transform3D = player.global_transform.translated(Vector3(4.0, 0.0, 0.0))
		player.call("_apply_network_state", target, Vector3(2.0, 0.0, 0.0), true)
		player._physics_process(0.1)
		_check(player.global_position.x > target.origin.x - 4.0, "remote player interpolates toward network state")
	scene.queue_free()
	await get_tree().process_frame

func _test_replicated_player_restores_peer_authority() -> void:
	var player := (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.name = "42"
	add_child(player)
	_check(player.get_multiplayer_authority() == 42, "replicated player derives authority from its peer name")
	player.queue_free()
	await get_tree().process_frame

func _test_player_tag_visibility() -> void:
	var player := (load("res://scenes/player.tscn") as PackedScene).instantiate()
	player.name = "42"
	add_child(player)
	var label := player.get_node("PlayerTag/Name") as Label3D
	var network_manager := get_node("/root/NetworkManager")
	_check(not label.visible, "player tag starts hidden")
	network_manager.set("active_transport", &"steam")
	player.call("_apply_player_name", "Remote")
	_check(label.visible and label.text == "Remote", "remote Steam player shows its name")
	player.set_multiplayer_authority(multiplayer.get_unique_id())
	player.call("_apply_player_name", "Local")
	_check(not label.visible, "local player tag stays hidden")
	network_manager.set("active_transport", &"enet")
	player.queue_free()
	await get_tree().process_frame

func _test_connection_ui_exposes_explicit_actions() -> void:
	var packed := load("res://scenes/ui/ui_connection.tscn") as PackedScene
	_check(packed != null, "connection UI scene loads")
	if packed == null:
		return
	var ui := packed.instantiate()
	add_child(ui)
	_check(ui.get_node_or_null("%HostButton") != null, "connection UI exposes Host")
	_check(ui.get_node_or_null("%JoinButton") != null, "connection UI exposes Join")
	_check(ui.get_node_or_null("%DisconnectButton") != null, "connection UI exposes Disconnect")
	_check(ui.get_node_or_null("%AddressInput") != null, "connection UI exposes address/lobby input")
	_check(ui.get_node_or_null("%SteamBrowser") != null, "connection UI exposes Steam browser")
	_check(ui.get_node_or_null("%LobbyList") != null, "connection UI exposes Steam lobby list")
	_check(ui.get_node_or_null("%RefreshButton") != null, "connection UI exposes lobby refresh")
	_check(ui.get_node_or_null("%CopyLobbyButton") != null, "connection UI exposes lobby ID copy")
	ui.queue_free()
	await get_tree().process_frame

func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: %s" % message)
		return
	_failures += 1
	push_error("FAIL: %s" % message)
