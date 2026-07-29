extends SceneTree

var _failed := false


func _initialize() -> void:
	await process_frame
	var settings := root.get_node("Settings")
	var defaults: Dictionary = settings.get_bindings()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_K
	settings.replace_binding(&"shoot", key, false)
	_check(_has_key(KEY_K), "keyboard replacement failed")
	_check(_has_controller(), "controller binding was removed")
	settings.save()
	settings.restore_bindings(defaults)
	settings.reload()
	_check(_has_key(KEY_K), "binding did not reload")
	settings.reset_to_defaults()
	_check(_has_mouse(MOUSE_BUTTON_LEFT), "default was not restored")
	var options: Control = load("res://scenes/ui/options_menu.tscn").instantiate()
	root.add_child(options)
	await process_frame
	options.open()
	settings.replace_binding(&"shoot", key, false)
	options.call("_back")
	_check(_has_mouse(MOUSE_BUTTON_LEFT), "Back did not restore bindings")
	options.open()
	settings.replace_binding(&"shoot", key, false)
	options.call("_accept")
	_check(_has_key(KEY_K), "Accept discarded bindings")
	settings.reset_to_defaults()
	_check_defaults()
	quit(1 if _failed else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		push_error(message)


func _has_key(keycode: Key) -> bool:
	return InputMap.action_get_events(&"shoot").any(
		func(event: InputEvent) -> bool: return event is InputEventKey and event.physical_keycode == keycode
	)


func _has_mouse(button: MouseButton) -> bool:
	return InputMap.action_get_events(&"shoot").any(
		func(event: InputEvent) -> bool: return event is InputEventMouseButton and event.button_index == button
	)


func _has_controller() -> bool:
	return InputMap.action_get_events(&"shoot").any(
		func(event: InputEvent) -> bool: return event is InputEventJoypadButton or event is InputEventJoypadMotion
	)


func _check_defaults() -> void:
	var keys := {&"menu": KEY_ESCAPE, &"select": KEY_TAB, &"crouch": KEY_CTRL, &"sprint": KEY_SHIFT, &"interact": KEY_E, &"consumable": KEY_F}
	var buttons := {&"menu": JOY_BUTTON_START, &"select": JOY_BUTTON_BACK, &"crouch": JOY_BUTTON_B, &"sprint": JOY_BUTTON_LEFT_STICK, &"interact": JOY_BUTTON_X, &"consumable": JOY_BUTTON_DPAD_UP}
	for action: StringName in keys:
		_check(InputMap.action_get_events(action).any(func(event: InputEvent) -> bool: return event is InputEventKey and event.physical_keycode == keys[action]), "%s keyboard default is wrong" % action)
	for action: StringName in buttons:
		_check(InputMap.action_get_events(action).any(func(event: InputEvent) -> bool: return event is InputEventJoypadButton and event.button_index == buttons[action]), "%s controller default is wrong" % action)
	_check(InputMap.action_get_events(&"aim").any(func(event: InputEvent) -> bool: return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT), "aim mouse default is wrong")
	_check(InputMap.action_get_events(&"shoot").any(func(event: InputEvent) -> bool: return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT), "shoot mouse default is wrong")
	_check(InputMap.action_get_events(&"aim").any(func(event: InputEvent) -> bool: return event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_LEFT), "aim controller default is wrong")
	_check(InputMap.action_get_events(&"shoot").any(func(event: InputEvent) -> bool: return event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_RIGHT), "shoot controller default is wrong")
