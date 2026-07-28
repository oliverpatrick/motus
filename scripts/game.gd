class_name ThirdPersonGame
extends Node3D

const PLAYER_SCENE := preload("res://scenes/player.tscn")

@onready var players: Node3D = $Players
@onready var spawn_point: Marker3D = $SpawnPoint

func _enter_tree() -> void:
	SceneContext.third_person_game = self

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_remove_player)
	NetworkManager.session_started.connect(_on_session_started)
	NetworkManager.session_ended.connect(_clear_players)
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_on_session_started()

func _exit_tree() -> void:
	if SceneContext.third_person_game == self:
		SceneContext.third_person_game = null

func respawn_player(player: PlayerController) -> void:
	player.global_position = _spawn_position(player.get_multiplayer_authority())
	player.velocity = Vector3.ZERO

func _on_session_started() -> void:
	if multiplayer.is_server():
		_spawn_player.rpc(multiplayer.get_unique_id())

func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		_send_existing_players(peer_id)
		_spawn_player.rpc(peer_id)

func _send_existing_players(peer_id: int) -> void:
	var snapshots: Array[Dictionary] = []
	for player in players.get_children():
		snapshots.append({
			"peer_id": player.get_multiplayer_authority(),
			"transform": player.global_transform,
			"steam_name": player.steam_name,
		})
	_sync_existing_players.rpc_id(peer_id, snapshots)

@rpc("authority", "call_remote", "reliable")
func _sync_existing_players(snapshots: Array[Dictionary]) -> void:
	for snapshot in snapshots:
		var peer_id: int = snapshot["peer_id"]
		if players.has_node(str(peer_id)):
			continue
		var player := PLAYER_SCENE.instantiate() as PlayerController
		player.name = str(peer_id)
		player.set_multiplayer_authority(peer_id)
		player.global_transform = snapshot["transform"]
		players.add_child(player)
		player._apply_player_name(snapshot["steam_name"])

@rpc("any_peer", "call_remote", "reliable")
func _submit_player_name(player_name: String) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server():
		_accept_player_name(peer_id, player_name)

func _accept_player_name(peer_id: int, player_name: String) -> void:
	if not multiplayer.is_server() or NetworkManager.active_transport != &"steam":
		return
	var player := players.get_node_or_null(str(peer_id)) as PlayerController
	if player == null:
		return
	var clean_name := player_name.strip_edges().left(64)
	player._apply_player_name(clean_name)
	_receive_player_name.rpc(peer_id, clean_name)

@rpc("authority", "call_remote", "reliable")
func _receive_player_name(peer_id: int, player_name: String) -> void:
	var player := players.get_node_or_null(str(peer_id)) as PlayerController
	if player != null:
		player._apply_player_name(player_name)

@rpc("authority", "call_local", "reliable")
func _spawn_player(peer_id: int) -> void:
	if players.has_node(str(peer_id)):
		return
	var player := PLAYER_SCENE.instantiate() as PlayerController
	player.name = str(peer_id)
	player.set_multiplayer_authority(peer_id)
	player.position = _spawn_position(peer_id)
	players.add_child(player, true)

func _remove_player(peer_id: int) -> void:
	var player := players.get_node_or_null(str(peer_id))
	if player != null:
		player.queue_free()

func _clear_players() -> void:
	for player in players.get_children():
		players.remove_child(player)
		player.queue_free()

func _spawn_position(peer_id: int) -> Vector3:
	var angle := float(peer_id % 16) / 16.0 * TAU
	return spawn_point.global_position + Vector3(cos(angle), 0.0, sin(angle)) * 1.5
