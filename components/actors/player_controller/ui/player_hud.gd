extends Control

@export var minimap_rect: TextureRect
@export var health: HealthComponent
@export var stamina: StaminaComponent
@export_range(0.05, 2.0, 0.05) var debug_refresh_interval := 0.1

var _debug_elapsed := 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var authority := is_multiplayer_authority()
	set_process(authority)
	set_process_unhandled_input(authority)
	%PauseMenu.closed.connect($Crosshair.show)
	if authority:
		NetworkManager.session_notification.connect(notify)
		NetworkManager.session_left.connect(_return_to_main_menu)
		health.changed.connect(_update_health)
		stamina.changed.connect(_update_stamina)
		_update_health(health.current, health.maximum)
		_update_stamina(stamina.current, stamina.maximum)
	var minimap_viewport: SubViewport = get_node("../../MinimapSubview")
	if minimap_rect:
		minimap_rect.texture = minimap_viewport.get_texture()
	%DebugPanel.hide()


func _process(delta: float) -> void:
	if not OS.is_debug_build() or not %DebugPanel.visible:
		return
	_debug_elapsed += delta
	if _debug_elapsed < debug_refresh_interval:
		return
	_debug_elapsed = 0.0
	var player := get_node("../..") as PlayerController
	var pressed: Array[String] = []
	for action in InputMap.get_actions():
		if Input.is_action_pressed(action):
			pressed.append(str(action))
	var weapon := player.equipment.selected_weapon()
	%DebugText.text = "FPS: %d\nSTATE: %s\nINPUTS: %s\nPEER: %d (%s)\nTRANSPORT: %s\nPOSITION: %s\nVELOCITY: %s\nHEALTH: %.1f / %.1f\nSTAMINA: %.1f / %.1f\nWEAPON: %s\nCAMERA: %s" % [Engine.get_frames_per_second(), player.locomotion_state_machine.current_state_name, pressed, multiplayer.get_unique_id(), "HOST" if multiplayer.is_server() else "CLIENT", NetworkManager.transport_name, player.global_position, player.velocity, health.current, health.maximum, stamina.current, stamina.maximum, weapon.display_name if weapon else "NONE", "FIRST PERSON" if player.get_node("CameraController/Head/FirstPersonCamera").current else "THIRD PERSON"]

func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.physical_keycode == KEY_F3 and event.pressed and not event.echo:
		%DebugPanel.visible = not %DebugPanel.visible
		get_viewport().set_input_as_handled()
		return
	if is_multiplayer_authority() and event.is_action_pressed("menu") and not %PauseMenu.visible:
		$Crosshair.hide()
		%PauseMenu.open()
		get_viewport().set_input_as_handled()


func set_erased_visible(value: bool) -> void:
	%Erased.visible = value


func is_pause_open() -> bool:
	return %PauseMenu.visible


func _update_health(current: float, maximum: float) -> void:
	%HealthBar.max_value = maximum
	%HealthBar.value = current


func _update_stamina(current: float, maximum: float) -> void:
	%StaminaBar.max_value = maximum
	%StaminaBar.value = current


func notify(message: String) -> void:
	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	%Notifications.add_child(label)
	await get_tree().create_timer(4.0).timeout
	if is_instance_valid(label):
		label.queue_free()


func _return_to_main_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
