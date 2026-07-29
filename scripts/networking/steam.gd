class_name SteamNetworking
extends Node

signal session_started(info: Dictionary)
signal session_joined(info: Dictionary)
signal session_left
signal sessions_updated(sessions: Array)
signal session_error(message: String)

const MAX_PLAYERS := 4
const APP_ID := 480
var lobby_id := 0
var pending_visibility := "friends"
var initialized := false


func available() -> bool:
	return initialized and Steam.isSteamRunning()


func _ready() -> void:
	if not Engine.has_singleton("Steam"):
		return
	var result: Dictionary = Steam.steamInitEx(APP_ID, true)
	initialized = result.get("status", -1) == Steam.STEAM_API_INIT_RESULT_OK
	if not initialized:
		push_warning("Steam initialization failed: %s" % result.get("verbal", result))
		return
	Steam.lobby_created.connect(_on_lobby_created)
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.lobby_match_list.connect(_on_lobby_match_list)


func host(visibility := "friends") -> Error:
	if not available():
		return ERR_UNAVAILABLE
	pending_visibility = visibility
	Steam.createLobby(Steam.LOBBY_TYPE_PUBLIC if visibility == "public" else Steam.LOBBY_TYPE_FRIENDS_ONLY, MAX_PLAYERS)
	return OK
	

func join(value: String) -> Error:
	if not available() or not value.is_valid_int():
		return ERR_INVALID_PARAMETER
	Steam.joinLobby(value.to_int())
	return OK


func leave() -> void:
	if lobby_id and available():
		Steam.leaveLobby(lobby_id)
	lobby_id = 0
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session_left.emit()


func refresh_sessions() -> void:
	if not available():
		sessions_updated.emit([])
		return
	Steam.addRequestLobbyListStringFilter("visibility", "public", Steam.LOBBY_COMPARISON_EQUAL)
	Steam.requestLobbyList()


func invite_friends() -> void:
	if lobby_id and available():
		Steam.activateGameOverlayInviteDialog(lobby_id)


func _on_lobby_created(connect_result: int, value: int) -> void:
	if connect_result != 1:
		session_error.emit("Steam lobby creation failed")
		return
	lobby_id = value
	Steam.setLobbyData(lobby_id, "host", Steam.getPersonaName())
	Steam.setLobbyData(lobby_id, "visibility", pending_visibility)
	Steam.setLobbyData(lobby_id, "build", ProjectSettings.get_setting("application/config/version", "dev"))
	var error := _install_peer(Steam.getSteamID())
	if error == OK:
		session_started.emit(_lobby_info(lobby_id))
	else:
		session_error.emit(error_string(error))


func _on_lobby_joined(value: int, _permissions: int, _locked: bool, response: int) -> void:
	if response != 1:
		session_error.emit("Steam lobby join failed")
		return
	if lobby_id == value and multiplayer.has_multiplayer_peer():
		return
	lobby_id = value
	var owner_id: int = Steam.getLobbyOwner(lobby_id)
	var error := _install_peer(owner_id)
	if error != OK:
		session_error.emit(error_string(error))
		return
	var info := _lobby_info(value)
	session_joined.emit(info)

func _install_peer(owner_id: int) -> Error:
	var peer := SteamMultiplayerPeer.new()
	var error: Error = peer.create_host(0) if owner_id == Steam.getSteamID() else peer.create_client(owner_id, 0)
	if error == OK:
		multiplayer.multiplayer_peer = peer
	return error


func _on_lobby_match_list(lobbies: Array) -> void:
	var sessions: Array[Dictionary] = []
	for value in lobbies:
		sessions.append(_lobby_info(int(value)))
	sessions_updated.emit(sessions)


func _lobby_info(value: int) -> Dictionary:
	return {"transport": "Steam", "host": Steam.getLobbyData(value, "host"), "visibility": Steam.getLobbyData(value, "visibility"), "session_id": str(value), "players": Steam.getNumLobbyMembers(value)}
