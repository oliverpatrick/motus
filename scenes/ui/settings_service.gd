extends Node

const DEFAULTS_PATH := "res://configs/settings.cfg"
const USER_PATH := "user://settings.cfg"
const RESOLUTIONS := [
	Vector2i(1152, 648),
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]
const WINDOW_MODES := ["windowed", "borderless", "fullscreen"]
const INPUT_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right", &"jump",
	&"menu", &"select", &"crouch", &"sprint", &"interact", &"consumable", &"aim", &"shoot",
	&"change_camera",
]

var _values := ConfigFile.new()
var _default_bindings := {}


func _ready() -> void:
	_default_bindings = get_bindings()
	reload()


func get_value(section: String, key: String) -> Variant:
	return _values.get_value(section, key)


func set_value(section: String, key: String, value: Variant) -> void:
	_values.set_value(section, key, value)
	_validate()


func apply(section := "") -> void:
	if section.is_empty() or section == "general":
		Engine.max_fps = get_value("general", "max_fps")
	if section.is_empty() or section == "display":
		_apply_display()
	if section.is_empty() or section == "sound":
		_set_bus_volume("Master", get_value("sound", "master_volume"))
		_set_bus_volume("Music", get_value("sound", "music_volume"))
		_set_bus_volume("Effects", get_value("sound", "effects_volume"))


func save() -> void:
	_validate()
	for action in INPUT_ACTIONS:
		_values.set_value("bindings", action, InputMap.action_get_events(action).map(var_to_str))
	_values.save(USER_PATH)


func reload() -> void:
	_values = _load_file(DEFAULTS_PATH)
	var saved := ConfigFile.new()
	if saved.load(USER_PATH) == OK:
		for section in saved.get_sections():
			for key in saved.get_section_keys(section):
				_values.set_value(section, key, saved.get_value(section, key))
		if saved.has_section_key("controls", "mouse_sensitivity") and not saved.has_section_key("general", "mouse_sensitivity"):
			_values.set_value("general", "mouse_sensitivity", saved.get_value("controls", "mouse_sensitivity"))
		if saved.has_section_key("controls", "invert_y") and not saved.has_section_key("general", "invert_y"):
			_values.set_value("general", "invert_y", saved.get_value("controls", "invert_y"))
	if _values.has_section("controls"):
		_values.erase_section("controls")
	_validate()
	_load_bindings()
	apply()


func reset_to_defaults() -> void:
	_values = _load_file(DEFAULTS_PATH)
	_validate()
	restore_bindings(_default_bindings)
	apply()


func get_bindings() -> Dictionary:
	var bindings := {}
	for action in INPUT_ACTIONS:
		bindings[action] = InputMap.action_get_events(action).map(func(event: InputEvent) -> InputEvent: return event.duplicate())
	return bindings


func replace_binding(action: StringName, event: InputEvent, controller: bool) -> void:
	if action not in INPUT_ACTIONS or _is_controller_event(event) != controller:
		return
	var events := InputMap.action_get_events(action).filter(
		func(existing: InputEvent) -> bool: return _is_controller_event(existing) != controller
	)
	events.append(event.duplicate())
	_set_action_events(action, events)


func restore_bindings(bindings: Dictionary) -> void:
	for action in INPUT_ACTIONS:
		if bindings.has(action):
			_set_action_events(action, bindings[action])


func _load_bindings() -> void:
	for action in INPUT_ACTIONS:
		var serialized: Variant = _values.get_value("bindings", action, [])
		if not serialized is Array or serialized.is_empty():
			continue
		var events: Array[InputEvent] = []
		for text: Variant in serialized:
			var event: Variant = str_to_var(str(text))
			if event is InputEvent:
				events.append(event)
		if not events.is_empty():
			_set_action_events(action, events)


func _set_action_events(action: StringName, events: Array) -> void:
	InputMap.action_erase_events(action)
	for event: Variant in events:
		if event is InputEvent:
			InputMap.action_add_event(action, event.duplicate())


func _is_controller_event(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


func _load_file(path: String) -> ConfigFile:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		push_error("Could not load settings from %s" % path)
	return config


func _validate() -> void:
	_values.set_value("general", "field_of_view", clampf(_number("general", "field_of_view", 75.0), 60.0, 110.0))
	_values.set_value("general", "max_fps", clampi(int(_number("general", "max_fps", 120)), 30, 240))
	_values.set_value("general", "mouse_sensitivity", clampf(_number("general", "mouse_sensitivity", 0.01), 0.001, 0.1))
	_values.set_value("general", "invert_y", bool(_values.get_value("general", "invert_y", false)))
	_values.set_value("general", "allow_session_joining", bool(_values.get_value("general", "allow_session_joining", true)))
	var visibility := str(_values.get_value("general", "session_visibility", "friends"))
	_values.set_value("general", "session_visibility", visibility if visibility in ["friends", "public"] else "friends")

	var mode := str(_values.get_value("display", "window_mode", "windowed"))
	_values.set_value("display", "window_mode", mode if mode in WINDOW_MODES else "windowed")
	var resolution: Variant = _values.get_value("display", "resolution", RESOLUTIONS[0])
	_values.set_value("display", "resolution", resolution if resolution in RESOLUTIONS else RESOLUTIONS[0])
	_values.set_value("display", "vsync", bool(_values.get_value("display", "vsync", true)))

	_values.set_value("sound", "master_volume", clampf(_number("sound", "master_volume", 1.0), 0.0, 1.0))
	_values.set_value("sound", "music_volume", clampf(_number("sound", "music_volume", 0.7), 0.0, 1.0))
	_values.set_value("sound", "effects_volume", clampf(_number("sound", "effects_volume", 1.0), 0.0, 1.0))


func _number(section: String, key: String, fallback: float) -> float:
	var value: Variant = _values.get_value(section, key, fallback)
	return float(value) if value is float or value is int else fallback


func _apply_display() -> void:
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return

	var mode: String = get_value("display", "window_mode")
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, mode == "borderless")
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if mode == "fullscreen" else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if mode != "fullscreen":
		DisplayServer.window_set_size(get_value("display", "resolution"))
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if get_value("display", "vsync") else DisplayServer.VSYNC_DISABLED
	)


func _set_bus_volume(bus_name: String, value: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index != -1:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(value, 0.0001)))
