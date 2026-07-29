class_name PauseMenu
extends Control

signal closed

@export var mouse_capture_component: MouseCaptureComponent

func _ready() -> void:
	%Resume.pressed.connect(close)
	%Options.pressed.connect(_open_options)
	%InviteFriends.pressed.connect(_network().invite_friends)
	%LeaveSession.pressed.connect(_leave_session)
	%OptionsMenu.closed.connect(_on_options_closed)
	hide()

func open() -> void:
	_sync_online()
	show()
	get_tree().paused = true
	mouse_capture_component.release_mouse()
	%Resume.grab_focus.call_deferred()

func close() -> void:
	get_tree().paused = false
	hide()
	mouse_capture_component.capture_mouse()
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("menu"):
		close()
		get_viewport().set_input_as_handled()

func _open_options() -> void:
	%Tabs.hide()
	%OptionsMenu.open()

func _on_options_closed() -> void:
	%Tabs.show()
	%Options.grab_focus.call_deferred()

func _sync_online() -> void:
	var network := _network()
	var info: Dictionary = network.session_info
	%Transport.text = "TRANSPORT: %s" % network.transport_name
	%Host.text = "HOST: %s" % info.get("host", "OFFLINE")
	%Visibility.text = "VISIBILITY: %s" % str(info.get("visibility", "PRIVATE")).to_upper()
	%SessionId.text = "SESSION: %s" % info.get("session_id", "NONE")
	%PlayerCount.text = "PLAYERS: %s" % info.get("players", 1)
	%InviteFriends.visible = network.is_session_active and network.transport_name == "Steam"

func _leave_session() -> void:
	_network().leave_session()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _network() -> Node:
	return get_node("/root/NetworkManager")
