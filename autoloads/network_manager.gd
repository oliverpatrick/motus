extends Node

signal session_started(info: Dictionary)
signal session_joined(info: Dictionary)
signal session_left
signal sessions_updated(sessions: Array)
signal session_error(message: String)
signal session_notification(message: String)

var transport_name := "Offline"
var session_info := {}
var is_session_active := false
var steam_available := false
var _transport: Node
var _steam := SteamNetworking.new()
var _enet := ENetNetworking.new()


func _ready() -> void:
	add_child(_steam)
	add_child(_enet)
	steam_available = _steam.available()
	for transport in [_steam, _enet]:
		transport.session_started.connect(_on_session_started)
		transport.session_joined.connect(_on_session_joined)
		transport.session_left.connect(_on_session_left)
		transport.session_error.connect(session_error.emit)
	_steam.sessions_updated.connect(sessions_updated.emit)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.connection_failed.connect(_on_connection_failed)


func host_session(visibility := "friends") -> Error:
	if steam_available:
		_transport = _steam
	else:
		_transport = _enet
	return _transport.host(visibility)


func join_session(session_id: String) -> Error:
	if steam_available:
		_transport = _steam
	else:
		_transport = _enet
	return _transport.join(session_id)


func leave_session() -> void:
	if _transport:
		_transport.leave()
	else:
		_on_session_left()


func refresh_sessions() -> void:
	if steam_available:
		_steam.refresh_sessions()
	else:
		sessions_updated.emit([])


func invite_friends() -> void:
	if steam_available and _transport == _steam:
		_steam.invite_friends()


func notify_session(message: String) -> void:
	if not multiplayer.has_multiplayer_peer():
		session_notification.emit(message)
	elif multiplayer.is_server():
		_broadcast_session_notification.rpc(message)
	else:
		_request_session_notification.rpc_id(1, message)


@rpc("any_peer", "call_remote", "reliable")
func _request_session_notification(message: String) -> void:
	if multiplayer.is_server():
		_broadcast_session_notification.rpc(message)


@rpc("authority", "call_local", "reliable")
func _broadcast_session_notification(message: String) -> void:
	session_notification.emit(message)


func _on_session_started(info: Dictionary) -> void:
	_set_session(info)
	session_started.emit(info)


func _on_session_joined(info: Dictionary) -> void:
	_set_session(info)
	session_joined.emit(info)


func _set_session(info: Dictionary) -> void:
	session_info = info
	transport_name = info.get("transport", "Offline")
	is_session_active = true


func _on_session_left() -> void:
	transport_name = "Offline"
	session_info = {}
	is_session_active = false
	session_left.emit()


func _on_server_disconnected() -> void:
	_disconnect("Host disconnected")


func _on_connection_failed() -> void:
	_disconnect("Connection failed")


func _disconnect(message: String) -> void:
	if not is_session_active:
		return
	session_error.emit(message)
	leave_session()
