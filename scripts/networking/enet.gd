class_name ENetNetworking
extends Node

signal session_started(info: Dictionary)
signal session_joined(info: Dictionary)
signal session_left
signal session_error(message: String)

var enet_peer: ENetMultiplayerPeer
var port := 9999
var address := "127.0.0.1"


func host(visibility := "private") -> Error:
	enet_peer = ENetMultiplayerPeer.new()
	var error := enet_peer.create_server(port)
	if error != OK:
		enet_peer.close()
		session_error.emit(error_string(error))
		return error
	multiplayer.multiplayer_peer = enet_peer
	session_started.emit({"transport": "ENet", "host": address, "visibility": visibility, "session_id": str(port), "players": 1})
	return OK
	

func join(session_address := address) -> Error:
	enet_peer = ENetMultiplayerPeer.new()
	var error := enet_peer.create_client(session_address, port)
	if error != OK:
		enet_peer.close()
		session_error.emit(error_string(error))
		return error
	multiplayer.multiplayer_peer = enet_peer
	session_joined.emit({"transport": "ENet", "host": session_address, "visibility": "private", "session_id": "%s:%d" % [session_address, port], "players": 1})
	return OK


func leave() -> void:
	if enet_peer:
		enet_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session_left.emit()
