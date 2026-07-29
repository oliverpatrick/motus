extends Control

signal new_game_requested
signal load_game_requested
signal multiplayer_requested
signal options_requested
signal credits_requested


func _ready() -> void:
	%NewGame.grab_focus.call_deferred()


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


func _on_load_game_pressed() -> void:
	load_game_requested.emit()


func _on_multiplayer_pressed() -> void:
	multiplayer_requested.emit()


func _on_options_pressed() -> void:
	options_requested.emit()


func _on_credits_pressed() -> void:
	credits_requested.emit()
