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

func _enter_tree() -> void:
	SceneContext.connection = self

func _ready() -> void:
	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	disconnect_button.pressed.connect(_on_disconnect_pressed)
	#NetworkManager.transport_changed.connect(_on_transport_changed)
	#NetworkManager.status_changed.connect(_on_status_changed)
	#NetworkManager.session_started.connect(_on_session_started)
	#NetworkManager.session_ended.connect(_on_session_ended)
	#_on_transport_changed(NetworkManager.active_transport)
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
	if transport == &"steam":
		address_input.placeholder_text = "Steam lobby ID"
	else:
		address_input.placeholder_text = "IP address (127.0.0.1)"

func _on_status_changed(status: String) -> void:
	status_label.text = status
	if NetworkManager.current_lobby_id != 0:
		status_label.text += "\nLobby ID: %d" % NetworkManager.current_lobby_id

func _set_controls_enabled(enabled: bool) -> void:
	host_button.disabled = not enabled
	join_button.disabled = not enabled
	address_input.editable = enabled
	port_input.editable = enabled
	disconnect_button.disabled = enabled

func _show_menu(visible: bool) -> void:
	menu.visible = visible
	if hud != null:
		hud.visible = not visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
