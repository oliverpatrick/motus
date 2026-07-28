class_name UIConnection
extends Control

@export var hud: Control

@onready var menu: Control = %Menu
@onready var address_input: LineEdit = %AddressInput
@onready var port_input: SpinBox = %PortInput
@onready var status_label: Label = %StatusLabel
@onready var transport_label: Label = %TransportLabel
@onready var host_button: Button = %HostButton
@onready var join_button: Button = %JoinButton
@onready var disconnect_button: Button = %DisconnectButton
@onready var steam_browser: VBoxContainer = %SteamBrowser
@onready var lobby_list: VBoxContainer = %LobbyList
@onready var refresh_button: Button = %RefreshButton
@onready var copy_lobby_button: Button = %CopyLobbyButton

func _enter_tree() -> void:
	SceneContext.connection = self

func _ready() -> void:
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	disconnect_button.pressed.connect(_on_disconnect_pressed)
	refresh_button.pressed.connect(NetworkManager.request_friend_lobbies)
	copy_lobby_button.pressed.connect(_copy_lobby_id)
	NetworkManager.transport_changed.connect(_on_transport_changed)
	NetworkManager.status_changed.connect(_on_status_changed)
	NetworkManager.session_started.connect(_on_session_started)
	NetworkManager.session_ended.connect(_on_session_ended)
	NetworkManager.lobbies_found.connect(_show_lobbies)
	_on_transport_changed(NetworkManager.active_transport)
	_on_status_changed("Ready")
	_show_menu(true)

func _exit_tree() -> void:
	if SceneContext.connection == self:
		SceneContext.connection = null

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and SceneContext.local_player != null:
		_show_menu(not menu.visible)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not menu.visible:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_host_pressed() -> void:
	_set_controls_enabled(false)
	var error := NetworkManager.host("", int(port_input.value))
	if error != OK:
		_set_controls_enabled(true)

func _on_join_pressed() -> void:
	_set_controls_enabled(false)
	var target := address_input.text.strip_edges()
	var error := NetworkManager.join(target, int(port_input.value))
	if error != OK:
		_set_controls_enabled(true)

func _join_steam_lobby(lobby_id: int) -> void:
	NetworkManager.disconnect_session()
	_set_controls_enabled(false)
	var error := NetworkManager.join_steam(lobby_id)
	if error != OK:
		_set_controls_enabled(true)

func _on_disconnect_pressed() -> void:
	NetworkManager.disconnect_session()

func _on_session_started() -> void:
	_show_menu(false)
	_set_controls_enabled(false)
	disconnect_button.disabled = false

func _on_session_ended() -> void:
	_show_menu(true)
	_set_controls_enabled(true)

func _on_transport_changed(transport: StringName) -> void:
	transport_label.text = "Transport: %s" % String(transport).to_upper()
	var is_steam := transport == &"steam"
	address_input.visible = not is_steam
	port_input.visible = not is_steam
	join_button.visible = not is_steam
	steam_browser.visible = is_steam
	if is_steam:
		NetworkManager.request_friend_lobbies()

func _on_status_changed(status: String) -> void:
	status_label.text = status
	if NetworkManager.current_lobby_id != 0:
		status_label.text += "\nLobby ID: %d" % NetworkManager.current_lobby_id
	copy_lobby_button.visible = NetworkManager.current_lobby_id != 0

func _show_lobbies(lobbies: Array[Dictionary]) -> void:
	for child in lobby_list.get_children():
		child.queue_free()
	for lobby in lobbies:
		var row := HBoxContainer.new()
		var host := Label.new()
		host.text = lobby["host"]
		host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button := Button.new()
		button.text = "Join"
		button.pressed.connect(_join_steam_lobby.bind(lobby["id"]))
		row.add_child(host)
		row.add_child(button)
		lobby_list.add_child(row)

func _copy_lobby_id() -> void:
	DisplayServer.clipboard_set(str(NetworkManager.current_lobby_id))

func _set_controls_enabled(enabled: bool) -> void:
	host_button.disabled = not enabled
	join_button.disabled = not enabled
	address_input.editable = enabled
	port_input.editable = enabled
	disconnect_button.disabled = enabled
	refresh_button.disabled = not enabled

func _show_menu(show_menu: bool) -> void:
	menu.visible = show_menu
	if hud != null:
		hud.visible = not show_menu
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if show_menu else Input.MOUSE_MODE_CAPTURED
