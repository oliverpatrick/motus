extends Node

signal transport_changed(name: StringName)
signal status_changed(status: String)
signal session_started
signal session_ended
signal connection_failed(message: String)

const DEFAULT_PORT := 9999
const MAX_CLIENTS := 8
const STEAM_TEST_APP_ID := 480

var use_steam := false
var active_transport: StringName = &"enet"
var current_lobby_id := 0
var _enet_peer: ENetMultiplayerPeer
var _steam_peer: MultiplayerPeer

func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	configure_steam(true)

func host(address: String = "", port: int = DEFAULT_PORT) -> Error:
	disconnect_session()
	if use_steam:
		return _host_steam()

	_enet_peer = ENetMultiplayerPeer.new()
	var error := _enet_peer.create_server(port, MAX_CLIENTS)
	if error != OK:
		_fail("Could not host on port %d: %s" % [port, error_string(error)])
		return error
	multiplayer.multiplayer_peer = _enet_peer
	status_changed.emit("Hosting on port %d" % port)
	session_started.emit()
	return OK

func join(address: String = "127.0.0.1", port: int = DEFAULT_PORT) -> Error:
	disconnect_session()
	if use_steam:
		return join_steam(address.to_int())

	_enet_peer = ENetMultiplayerPeer.new()
	var error := _enet_peer.create_client(address if not address.is_empty() else "127.0.0.1", port)
	if error != OK:
		_fail("Could not connect: %s" % error_string(error))
		return error
	multiplayer.multiplayer_peer = _enet_peer
	status_changed.emit("Connecting to %s:%d..." % [address, port])
	return OK

func disconnect_session() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if current_lobby_id != 0 and Engine.has_singleton("Steam"):
		Steam.leaveLobby(current_lobby_id)
	current_lobby_id = 0
	_enet_peer = null
	_steam_peer = null
	status_changed.emit("Disconnected")
	session_ended.emit()

func configure_steam(enabled: bool) -> bool:
	use_steam = enabled
	if not enabled:
		_set_transport(&"enet")
		return true
	if not Engine.has_singleton("Steam"):
		_fail("GodotSteam is not available; using ENet instead")
		use_steam = false
		_set_transport(&"enet")
		return false
	if not ClassDB.class_exists("SteamMultiplayerPeer"):
		_fail("SteamMultiplayerPeer is not installed; using ENet instead")
		use_steam = false
		_set_transport(&"enet")
		return false
	var initialized: bool = Steam.steamInit(STEAM_TEST_APP_ID, true)
	if not initialized:
		_fail("Steam failed to initialize; using ENet instead")
		use_steam = false
		_set_transport(&"enet")
		return false
	Steam.initRelayNetworkAccess()
	_steam_peer = ClassDB.instantiate("SteamMultiplayerPeer") as MultiplayerPeer
	if _steam_peer == null:
		use_steam = false
		_set_transport(&"enet")
		return false
	_set_transport(&"steam")
	return true

func _set_transport(transport: StringName) -> void:
	if active_transport == transport:
		return
	active_transport = transport
	transport_changed.emit(transport)

func join_steam(lobby_id: int) -> Error:
	if not use_steam or lobby_id <= 0:
		_fail("Enter a valid Steam lobby ID")
		return ERR_INVALID_PARAMETER
	_connect_steam_signal(&"lobby_joined", _on_steam_lobby_joined)
	Steam.joinLobby(lobby_id)
	status_changed.emit("Joining Steam lobby %d..." % lobby_id)
	return OK

func _host_steam() -> Error:
	if _steam_peer == null and not configure_steam(true):
		return ERR_UNAVAILABLE
	_connect_steam_signal(&"lobby_created", _on_steam_lobby_created)
	Steam.createLobby(Steam.LOBBY_TYPE_PUBLIC, MAX_CLIENTS)
	status_changed.emit("Creating Steam lobby...")
	return OK

func _connect_steam_signal(signal_name: StringName, callback: Callable) -> void:
	if Steam.is_connected(signal_name, callback):
		Steam.disconnect(signal_name, callback)
	Steam.connect(signal_name, callback, CONNECT_ONE_SHOT)

func _on_steam_lobby_created(result: int, lobby_id: int) -> void:
	if result != Steam.RESULT_OK:
		_fail("Steam lobby creation failed (%d)" % result)
		return
	current_lobby_id = lobby_id
	_steam_peer.create_host()
	multiplayer.multiplayer_peer = _steam_peer
	status_changed.emit("Steam lobby %d" % lobby_id)
	session_started.emit()

func _on_steam_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	if response != Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		_fail("Steam lobby join failed (%d)" % response)
		return
	current_lobby_id = lobby_id
	_steam_peer.create_client(Steam.getLobbyOwner(lobby_id))
	multiplayer.multiplayer_peer = _steam_peer
	status_changed.emit("Connecting through Steam...")

func _on_connected_to_server() -> void:
	status_changed.emit("Connected")
	session_started.emit()

func _on_connection_failed() -> void:
	_fail("Connection failed")
	disconnect_session()

func _on_server_disconnected() -> void:
	_fail("Server disconnected")
	disconnect_session()

func _fail(message: String) -> void:
	push_warning(message)
	connection_failed.emit(message)
	status_changed.emit(message)
