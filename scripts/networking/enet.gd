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
	

func join(endpoint := "%s:%d" % [address, port]) -> Error:
	var parsed := parse_endpoint(endpoint)
	if parsed.is_empty():
		session_error.emit("ENTER AN ADDRESS AND PORT, E.G. localhost:9999")
		return ERR_INVALID_PARAMETER
	enet_peer = ENetMultiplayerPeer.new()
	var error := enet_peer.create_client(parsed.host, parsed.port)
	if error != OK:
		enet_peer.close()
		session_error.emit(error_string(error))
		return error
	multiplayer.multiplayer_peer = enet_peer
	session_joined.emit({"transport": "ENet", "host": parsed.host, "visibility": "private", "session_id": endpoint, "players": 1})
	return OK


static func parse_endpoint(endpoint: String) -> Dictionary:
	var separator := endpoint.rfind(":")
	if separator <= 0:
		return {}
	var host_addr := endpoint.left(separator).strip_edges()
	var port_text := endpoint.substr(separator + 1).strip_edges()
	if host_addr.is_empty() or not port_text.is_valid_int():
		return {}
	var host_port := port_text.to_int()
	return {"host": host_addr, "port": host_port} if host_port >= 1 and host_port <= 65535 else {}


func leave() -> void:
	if enet_peer:
		enet_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session_left.emit()
