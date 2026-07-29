extends Node

func _ready() -> void:
	if multiplayer.has_multiplayer_peer() or not Settings.get_value("general", "allow_session_joining"):
		return
	get_node("/root/NetworkManager").host_session(Settings.get_value("general", "session_visibility"))
