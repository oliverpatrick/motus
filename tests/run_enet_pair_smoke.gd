extends SceneTree

const PORT := 9999
var mode := ""
var elapsed := 0.0
var checked := false
var local_id := 1

func _initialize() -> void:
	await process_frame
	mode = OS.get_cmdline_user_args()[0]
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT) if mode == "host" else peer.create_client("127.0.0.1", PORT)
	if error != OK:
		push_error("%s peer creation failed: %s" % [mode, error_string(error)])
		quit(1)
		return
	root.multiplayer.multiplayer_peer = peer
	if mode == "client":
		await root.multiplayer.connected_to_server
	local_id = root.multiplayer.get_unique_id()
	change_scene_to_file("res://scenes/test_scenes/test_level.tscn")

func _process(delta: float) -> bool:
	elapsed += delta
	var players := current_scene.get_node_or_null("Game/MultiplayerSession/Players") if current_scene else null
	if players and not checked and players.get_child_count() == 2 and players.has_node(str(local_id)):
		checked = true
		if mode == "client":
			quit()
	elif mode == "host" and checked and players and players.get_child_count() == 1:
		quit()
	if elapsed > 10.0:
		push_error("%s timed out; peer=%s players=%s" % [mode, root.multiplayer.get_unique_id(), players.get_children().map(func(node: Node) -> String: return node.name) if players else []])
		quit(1)
	return false
