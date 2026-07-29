extends Control

signal closed

const SECTIONS := {
	"general": ["field_of_view", "max_fps", "mouse_sensitivity", "invert_y", "allow_session_joining", "session_visibility"],
	"display": ["window_mode", "resolution", "vsync"],
	"sound": ["master_volume", "music_volume", "effects_volume"],
}
const BINDING_ACTIONS := {
	&"move_forward": "MOVE FORWARD", &"move_back": "MOVE BACK", &"move_left": "MOVE LEFT",
	&"move_right": "MOVE RIGHT", &"jump": "JUMP", &"menu": "MENU", &"select": "SELECT",
	&"crouch": "CROUCH", &"sprint": "SPRINT", &"interact": "INTERACT",
	&"consumable": "CONSUMABLE", &"aim": "AIM", &"shoot": "SHOOT",
	&"change_camera": "CHANGE CAMERA",
}
const RESOLUTIONS := [
	Vector2i(1152, 648),
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]
const WINDOW_MODES := ["windowed", "borderless", "fullscreen"]

@onready var _pages := [%GeneralPage, %DisplayPage, %SoundPage, %ControlsPage]
@onready var _first_controls := [%FieldOfView, %WindowMode, %MasterVolume]

var _snapshot := {}
var _binding_snapshot := {}
var _binding_buttons := {}
var _capture_action := &""
var _capture_controller := false
var _syncing := false


func _ready() -> void:
	%WindowMode.add_item("WINDOWED")
	%WindowMode.add_item("BORDERLESS")
	%WindowMode.add_item("FULLSCREEN")
	for resolution in RESOLUTIONS:
		%Resolution.add_item("%d × %d" % [resolution.x, resolution.y])
	%Tabs.tab_changed.connect(_show_tab)
	%FieldOfView.value_changed.connect(func(value: float) -> void: _change("general", "field_of_view", value))
	%MaxFps.value_changed.connect(func(value: float) -> void: _change("general", "max_fps", int(value)))
	%WindowMode.item_selected.connect(func(index: int) -> void: _change("display", "window_mode", WINDOW_MODES[index]))
	%Resolution.item_selected.connect(func(index: int) -> void: _change("display", "resolution", RESOLUTIONS[index]))
	%Vsync.toggled.connect(func(value: bool) -> void: _change("display", "vsync", value))
	%MasterVolume.value_changed.connect(func(value: float) -> void: _change("sound", "master_volume", value / 100.0))
	%MusicVolume.value_changed.connect(func(value: float) -> void: _change("sound", "music_volume", value / 100.0))
	%EffectsVolume.value_changed.connect(func(value: float) -> void: _change("sound", "effects_volume", value / 100.0))
	%MouseSensitivity.value_changed.connect(func(value: float) -> void: _change("general", "mouse_sensitivity", value))
	%InvertY.toggled.connect(func(value: bool) -> void: _change("general", "invert_y", value))
	%AllowSessionJoining.toggled.connect(func(value: bool) -> void: _change("general", "allow_session_joining", value))
	%SessionVisibility.add_item("FRIENDS")
	%SessionVisibility.add_item("PUBLIC")
	%SessionVisibility.item_selected.connect(func(index: int) -> void: _change("general", "session_visibility", ["friends", "public"][index]))
	_build_binding_rows()
	%Accept.pressed.connect(_accept)
	%Defaults.pressed.connect(_restore_defaults)
	%Back.pressed.connect(_back)
	_show_tab(0)


func open() -> void:
	_snapshot = _capture_values()
	_binding_snapshot = Settings.get_bindings()
	_sync_controls()
	show()
	%Tabs.current_tab = 0
	_show_tab(0)
	%FieldOfView.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _capture_action:
		_capture_input(event)
		return
	if not visible or not event.is_pressed() or event.is_echo():
		return
	if event.is_action("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.button_index == JOY_BUTTON_LEFT_SHOULDER:
		_select_tab(%Tabs.current_tab - 1)
	elif event is InputEventJoypadButton and event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
		_select_tab(%Tabs.current_tab + 1)
	elif event is InputEventKey and event.physical_keycode == KEY_W:
		_move_focus(false)
	elif event is InputEventKey and event.physical_keycode == KEY_S:
		_move_focus(true)


func _select_tab(index: int) -> void:
	%Tabs.current_tab = wrapi(index, 0, _pages.size())
	_show_tab(%Tabs.current_tab)
	get_viewport().set_input_as_handled()


func _show_tab(index: int) -> void:
	for page_index in _pages.size():
		_pages[page_index].visible = page_index == index
	if visible:
		(_first_controls[index] if index < _first_controls.size() else _binding_buttons.values()[0][0]).grab_focus.call_deferred()


func _move_focus(forward: bool) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused == null:
		return
	var next: Control = focused.find_next_valid_focus() if forward else focused.find_prev_valid_focus()
	if next != null:
		next.grab_focus()
		get_viewport().set_input_as_handled()


func _change(section: String, key: String, value: Variant) -> void:
	if _syncing:
		return
	Settings.set_value(section, key, value)
	if section != "display":
		Settings.apply(section)


func _sync_controls() -> void:
	_syncing = true
	%FieldOfView.value = Settings.get_value("general", "field_of_view")
	%MaxFps.value = Settings.get_value("general", "max_fps")
	%WindowMode.select(WINDOW_MODES.find(Settings.get_value("display", "window_mode")))
	%Resolution.select(RESOLUTIONS.find(Settings.get_value("display", "resolution")))
	%Vsync.button_pressed = Settings.get_value("display", "vsync")
	%MasterVolume.value = Settings.get_value("sound", "master_volume") * 100.0
	%MusicVolume.value = Settings.get_value("sound", "music_volume") * 100.0
	%EffectsVolume.value = Settings.get_value("sound", "effects_volume") * 100.0
	%MouseSensitivity.value = Settings.get_value("general", "mouse_sensitivity")
	%InvertY.button_pressed = Settings.get_value("general", "invert_y")
	%AllowSessionJoining.button_pressed = Settings.get_value("general", "allow_session_joining")
	%SessionVisibility.select(0 if Settings.get_value("general", "session_visibility") == "friends" else 1)
	_refresh_bindings()
	_syncing = false


func _capture_values() -> Dictionary:
	var values := {}
	for section in SECTIONS:
		values[section] = {}
		for key in SECTIONS[section]:
			values[section][key] = Settings.get_value(section, key)
	return values


func _accept() -> void:
	Settings.save()
	hide()
	closed.emit()
	Settings.apply()


func _restore_defaults() -> void:
	Settings.reset_to_defaults()
	_sync_controls()


func _back() -> void:
	_cancel_capture()
	for section in _snapshot:
		for key in _snapshot[section]:
			Settings.set_value(section, key, _snapshot[section][key])
	Settings.restore_bindings(_binding_snapshot)
	Settings.apply()
	hide()
	closed.emit()


func _build_binding_rows() -> void:
	for heading in ["ACTION", "KEYBOARD / MOUSE", "CONTROLLER"]:
		var header := Label.new()
		header.text = heading
		%Bindings.add_child(header)
	for action: StringName in BINDING_ACTIONS:
		var label := Label.new()
		label.text = BINDING_ACTIONS[action]
		%Bindings.add_child(label)
		var keyboard := Button.new()
		var controller := Button.new()
		keyboard.custom_minimum_size = Vector2(220, 38)
		controller.custom_minimum_size = Vector2(220, 38)
		keyboard.pressed.connect(_start_capture.bind(action, false, keyboard))
		controller.pressed.connect(_start_capture.bind(action, true, controller))
		%Bindings.add_child(keyboard)
		%Bindings.add_child(controller)
		_binding_buttons[action] = [keyboard, controller]


func _start_capture(action: StringName, controller: bool, button: Button) -> void:
	_cancel_capture()
	_capture_action = action
	_capture_controller = controller
	button.text = "PRESS INPUT"


func _capture_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		_cancel_capture()
		get_viewport().set_input_as_handled()
		return
	var controller := event is InputEventJoypadButton or event is InputEventJoypadMotion
	var valid := (event is InputEventKey or event is InputEventMouseButton) if not _capture_controller else controller
	if not valid or not event.is_pressed() or event.is_echo():
		return
	Settings.replace_binding(_capture_action, event, _capture_controller)
	_cancel_capture()
	get_viewport().set_input_as_handled()


func _cancel_capture() -> void:
	_capture_action = &""
	_refresh_bindings()


func _refresh_bindings() -> void:
	for action: StringName in _binding_buttons:
		var events := InputMap.action_get_events(action)
		_binding_buttons[action][0].text = _binding_text(events, false)
		_binding_buttons[action][1].text = _binding_text(events, true)


func _binding_text(events: Array[InputEvent], controller: bool) -> String:
	for event in events:
		if (event is InputEventJoypadButton or event is InputEventJoypadMotion) == controller:
			return event.as_text()
	return "UNBOUND"
