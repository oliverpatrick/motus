class_name MainMenu
extends Control

signal new_game_requested
signal load_game_requested
signal multiplayer_requested
signal options_requested
signal credits_requested


func _ready() -> void:
	%OptionsMenu.closed.connect(_on_options_closed)
	%MultiplayerMenu.closed.connect(_on_multiplayer_closed)
	_configure_build_menu()


func _configure_build_menu() -> void:
	var debug_build := OS.is_debug_build()
	%TestLevel.visible = debug_build
	for button: Button in [%NewGame, %LoadGame, %Credits]:
		button.disabled = debug_build

	var active_buttons: Array[Button]
	if debug_build:
		active_buttons = [%TestLevel, %Multiplayer, %Options, %Quit]
	else:
		active_buttons = [%NewGame, %LoadGame, %Multiplayer, %Options, %Credits, %Quit]
	_link_focus(active_buttons)
	active_buttons[0].grab_focus.call_deferred()


func _link_focus(buttons: Array[Button]) -> void:
	for index in buttons.size():
		var button := buttons[index]
		button.focus_neighbor_top = button.get_path_to(buttons[wrapi(index - 1, 0, buttons.size())])
		button.focus_neighbor_bottom = button.get_path_to(buttons[wrapi(index + 1, 0, buttons.size())])

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return

	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	var focused := get_viewport().gui_get_focus_owner()
	if focused == null:
		return

	if key_event.physical_keycode == KEY_W:
		focused.find_prev_valid_focus().grab_focus()
		get_viewport().set_input_as_handled()
	elif key_event.physical_keycode == KEY_S:
		focused.find_next_valid_focus().grab_focus()
		get_viewport().set_input_as_handled()


func set_version(value: String) -> void:
	%VersionLabel.text = "Version %s" % value


func set_online_status(value: String) -> void:
	%OnlineStatus.text = value


func _on_new_game_pressed() -> void:
	new_game_requested.emit()


func _on_test_level_pressed() -> void:
	if Settings.get_value("general", "allow_session_joining"):
		var error := NetworkManager.host_session(Settings.get_value("general", "session_visibility"))
		if error == OK and not NetworkManager.is_session_active:
			await NetworkManager.session_started
	get_tree().change_scene_to_file("res://scenes/test_scenes/test_level.tscn")


func _on_load_game_pressed() -> void:
	load_game_requested.emit()


func _on_multiplayer_pressed() -> void:
	multiplayer_requested.emit()
	%Center.hide()
	%OnlineStatus.hide()
	%VersionLabel.hide()
	%MultiplayerMenu.open()

func _on_multiplayer_closed() -> void:
	%Center.show()
	%OnlineStatus.show()
	%VersionLabel.show()
	%Multiplayer.grab_focus.call_deferred()


func _on_options_pressed() -> void:
	options_requested.emit()
	%Center.hide()
	%OnlineStatus.hide()
	%VersionLabel.hide()
	%OptionsMenu.open()


func _on_options_closed() -> void:
	%Center.show()
	%OnlineStatus.show()
	%VersionLabel.show()
	%Options.grab_focus.call_deferred()


func _on_credits_pressed() -> void:
	credits_requested.emit()


func _on_quit_pressed() -> void:
	get_tree().quit()
