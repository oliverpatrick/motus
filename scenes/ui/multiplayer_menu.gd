class_name MultiplayerMenu
extends Control

signal closed

func _ready() -> void:
	%Tabs.set_tab_disabled(1, true)
	%Refresh.pressed.connect(_network().refresh_sessions)
	%JoinDirect.pressed.connect(_join_direct)
	%Endpoint.text_submitted.connect(func(_text: String) -> void: _join_direct())
	%Back.pressed.connect(_back)
	_network().sessions_updated.connect(_show_sessions)
	_network().session_joined.connect(func(_info: Dictionary) -> void: get_tree().change_scene_to_file("res://scenes/test_scenes/test_level.tscn"))
	_network().session_error.connect(func(message: String) -> void: %Status.text = message)
	hide()

func open() -> void:
	show()
	%DirectJoin.visible = not _network().steam_available
	%Refresh.visible = _network().steam_available
	%Status.text = "ADDRESS:PORT" if not _network().steam_available else "SEARCHING..."
	_network().refresh_sessions()
	(%Refresh if _network().steam_available else %Endpoint).grab_focus.call_deferred()

func _show_sessions(sessions: Array) -> void:
	for child in %LobbyList.get_children():
		child.queue_free()
	%Status.text = "NO PUBLIC GAMES FOUND" if sessions.is_empty() and _network().steam_available else %Status.text
	for session in sessions:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.text = "%s  |  %s PLAYERS  |  %s" % [session.get("host", "UNKNOWN"), session.get("players", 0), str(session.get("visibility", "public")).to_upper()]
		var join := Button.new()
		join.text = "JOIN"
		join.pressed.connect(_join.bind(str(session.get("session_id", ""))))
		row.add_child(label)
		row.add_child(join)
		%LobbyList.add_child(row)

func _join(session_id: String) -> void:
	%Status.text = "JOINING..."
	var error: Error = _network().join_session(session_id)
	if error != OK:
		%Status.text = error_string(error)

func _join_direct() -> void:
	var endpoint: String = %Endpoint.text.strip_edges()
	if ENetNetworking.parse_endpoint(endpoint).is_empty():
		%Status.text = "ENTER AN ADDRESS AND PORT, E.G. localhost:9999"
		return
	_join(endpoint)

func _back() -> void:
	hide()
	closed.emit()

func _network() -> Node:
	return get_node("/root/NetworkManager")
