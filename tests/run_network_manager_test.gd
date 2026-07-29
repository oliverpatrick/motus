extends SceneTree

var _failed := false


func _initialize() -> void:
	await process_frame
	var settings := root.get_node("Settings")
	_check(settings.get_value("general", "allow_session_joining") == true, "joining should default on")
	_check(settings.get_value("general", "session_visibility") == "private", "visibility should default private")
	var manager := root.get_node("NetworkManager")
	manager.set("steam_available", false)
	var result: Error = manager.host_session("private")
	_check(result == OK, "ENet fallback failed to host")
	_check(manager.get("transport_name") == "ENet", "wrong fallback transport")
	_check(root.multiplayer.multiplayer_peer is ENetMultiplayerPeer, "ENet peer was not installed")
	manager.leave_session()
	_check(not manager.get("is_session_active"), "session state did not clear")
	quit(1 if _failed else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		push_error(message)
