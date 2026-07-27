class_name NetworkManager
extends Node

## Centralized network management for multiplayer sessions.
## Handles player spawning, state synchronization, and network events.

signal player_connected(peer_id: int)
signal player_disconnected(peer_id: int)
signal server_started()
signal client_connected()
signal connection_failed()

const PLAYER_SCENE = preload("res://scenes/player.tscn")
const MAX_PLAYERS = 32

var players: Dictionary = {}
var local_player: PlayerController = null

func create_server(port: int = 7777, max_clients: int = MAX_PLAYERS) -> void:
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(port, max_clients)

	if error != OK:
		push_error("Failed to create server: %s" % error)
		connection_failed.emit()
		return

	multiplayer.multiplayer_peer = peer
	_setup_network_callbacks()
	server_started.emit()
	print("Server started on port %d" % port)

func join_server(address: String = "127.0.0.1", port: int = 7777) -> void:
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(address, port)

	if error != OK:
		push_error("Failed to create client: %s" % error)
		connection_failed.emit()
		return

	multiplayer.multiplayer_peer = peer
	_setup_network_callbacks()
	client_connected.emit()
	print("Connecting to %s:%d..." % [address, port])

func close_connection() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null

	for peer_id in players:
		if players[peer_id]:
			players[peer_id].queue_free()
	players.clear()
	local_player = null

func _setup_network_callbacks() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

	if not multiplayer.is_server():
		multiplayer.connected_to_server.connect(_on_connected_to_server)
		multiplayer.connection_failed.connect(_on_connection_failed)
		multiplayer.server_disconnected.connect(_on_server_disconnected)

func _on_peer_connected(peer_id: int) -> void:
	print("Peer connected: %d" % peer_id)

	if multiplayer.is_server():
		_spawn_player(peer_id)

	player_connected.emit(peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	print("Peer disconnected: %d" % peer_id)

	if players.has(peer_id):
		players[peer_id].queue_free()
		players.erase(peer_id)

	player_disconnected.emit(peer_id)

func _on_connected_to_server() -> void:
	print("Connected to server")
	# Server will spawn our player and sync it to us

func _on_connection_failed() -> void:
	print("Connection failed")
	connection_failed.emit()

func _on_server_disconnected() -> void:
	print("Server disconnected")
	close_connection()

func _spawn_player(peer_id: int) -> void:
	var player = PLAYER_SCENE.instantiate()
	player.name = "Player_%d" % peer_id
	player.set_multiplayer_authority(peer_id)

	# Set spawn position
	var spawn_point = _get_spawn_point()
	player.position = spawn_point

	get_tree().current_scene.add_child(player)
	players[peer_id] = player

	if peer_id == multiplayer.get_unique_id():
		local_player = player
		_setup_local_player(player)
	else:
		_setup_remote_player(player)

	print("Spawned player %d at %s" % [peer_id, str(spawn_point)])

func _setup_local_player(player: PlayerController) -> void:
	# Local player gets authority
	player.network_role = PlayerController.NetworkRole.AUTHORITY

	# Setup camera
	player.camera.current = true

	# Capture mouse
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Add UI if needed
	var hud = preload("res://ui/player_hud.tscn").instantiate() if ResourceLoader.exists("res://ui/player_hud.tscn") else null
	if hud:
		get_tree().current_scene.add_child(hud)
		hud.setup(player)

func _setup_remote_player(player: PlayerController) -> void:
	# Remote players are puppets
	player.network_role = PlayerController.NetworkRole.PUPPET

	# Disable their camera
	player.camera.current = false

func _get_spawn_point() -> Vector3:
	# Find spawn points in scene
	var spawns = get_tree().get_nodes_in_group("spawn_points")
	if spawns.size() > 0:
		return spawns[randi() % spawns.size()].global_position
	return Vector3.ZERO

func get_player(peer_id: int) -> PlayerController:
	return players.get(peer_id)

func get_local_player() -> PlayerController:
	return local_player
