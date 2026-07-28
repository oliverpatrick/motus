extends Node

signal transport_changed(name: StringName)
signal status_changed(status: String)
signal session_started
signal session_ended
signal connection_failed(message: String)
signal lobbies_found(lobbies: Array[Dictionary])

const DEFAULT_PORT := 9999
const MAX_CLIENTS := 8
const STEAM_TEST_APP_ID := 480
const STEAM_LOBBY_KEY := "motus_project"
const STEAM_LOBBY_VALUE := "motus"
const STEAM_JOIN_TIMEOUT := 10.0

var use_steam := false
var active_transport: StringName = &"enet"
var current_lobby_id := 0
var _enet_peer: ENetMultiplayerPeer
var _steam_peer: MultiplayerPeer
var _pending_lobby_id := 0

func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	configure_steam(true)

func _process(_delta: float) -> void:
	if use_steam:
		Steam.run_callbacks()

func host(_address: String = "", port: int = DEFAULT_PORT) -> Error:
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
	_pending_lobby_id = 0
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
	var initialized: bool = Steam.steamInit(STEAM_TEST_APP_ID, false)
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
	_pending_lobby_id = lobby_id
	Steam.joinLobby(lobby_id)
	status_changed.emit("Joining Steam lobby %d..." % lobby_id)
	get_tree().create_timer(STEAM_JOIN_TIMEOUT).timeout.connect(_on_steam_join_timeout.bind(lobby_id))
	return OK

func request_friend_lobbies() -> void:
	if not use_steam:
		lobbies_found.emit([])
		return
	_connect_steam_signal(&"lobby_match_list", _on_steam_lobby_match_list)
	Steam.addRequestLobbyListStringFilter(STEAM_LOBBY_KEY, STEAM_LOBBY_VALUE, Steam.LOBBY_COMPARISON_EQUAL)
	Steam.addRequestLobbyListDistanceFilter(Steam.LOBBY_DISTANCE_FILTER_WORLDWIDE)
	Steam.requestLobbyList()
	status_changed.emit("Finding friends' lobbies...")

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
	Steam.setLobbyData(lobby_id, STEAM_LOBBY_KEY, STEAM_LOBBY_VALUE)
	_steam_peer = ClassDB.instantiate("SteamMultiplayerPeer") as MultiplayerPeer
	var error: Error = _steam_peer.call("create_host")
	if error != OK:
		_fail("Could not host through Steam: %s" % error_string(error))
		disconnect_session()
		return
	multiplayer.multiplayer_peer = _steam_peer
	status_changed.emit("Steam lobby %d" % lobby_id)
	session_started.emit()

func _on_steam_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	_pending_lobby_id = 0
	if response != Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		_fail("Steam lobby join failed (%d)" % response)
		return
	current_lobby_id = lobby_id
	_steam_peer = ClassDB.instantiate("SteamMultiplayerPeer") as MultiplayerPeer
	var error: Error = _steam_peer.call("create_client", Steam.getLobbyOwner(lobby_id))
	if error != OK:
		_fail("Could not connect through Steam: %s" % error_string(error))
		disconnect_session()
		return
	multiplayer.multiplayer_peer = _steam_peer
	status_changed.emit("Connecting through Steam...")

func _on_steam_lobby_match_list(lobby_ids: Array) -> void:
	var lobbies: Array[Dictionary] = []
	for lobby_id: int in lobby_ids:
		var owner_id: int = Steam.getLobbyOwner(lobby_id)
		if Steam.hasFriend(owner_id, Steam.FRIEND_FLAG_IMMEDIATE):
			lobbies.append({
				"id": lobby_id,
				"host": Steam.getFriendPersonaName(owner_id),
			})
	lobbies_found.emit(lobbies)
	status_changed.emit("Found %d friends' lobbies" % lobbies.size())

func _on_steam_join_timeout(lobby_id: int) -> void:
	if _pending_lobby_id != lobby_id:
		return
	disconnect_session()
	_fail("Steam lobby join timed out")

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
