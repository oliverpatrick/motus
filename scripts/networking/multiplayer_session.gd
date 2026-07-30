class_name MultiplayerSession
extends Node3D

func _ready() -> void:
	%PlayerSpawner.spawn_function = _make_player
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		multiplayer.peer_connected.connect(_on_peer_connected)
		multiplayer.peer_disconnected.connect(remove_player)
		spawn_player.call_deferred(1)
	elif not multiplayer.has_multiplayer_peer():
		spawn_player(1)

func _on_peer_connected(peer_id: int) -> void:
	spawn_player.call_deferred(peer_id)

func spawn_player(peer_id: int) -> Node:
	var existing := %Players.get_node_or_null(str(peer_id))
	if existing:
		return existing
	if multiplayer.has_multiplayer_peer():
		return %PlayerSpawner.spawn(peer_id)
	var player := _make_player(peer_id)
	%Players.add_child(player, true)
	return player

func _make_player(peer_id: int) -> Node:
	var player := preload("res://components/actors/player_controller/player_controller.tscn").instantiate()
	player.name = str(peer_id)
	player.set_multiplayer_authority(peer_id)
	player.transform = %SpawnPoint.transform
	return player

func remove_player(peer_id: int) -> void:
	var player := %Players.get_node_or_null(str(peer_id))
	if player:
		var player_name: String = player.display_name if not player.display_name.is_empty() else "Player %s" % peer_id
		NetworkManager.notify_session("%s left" % player_name)
		player.queue_free()
