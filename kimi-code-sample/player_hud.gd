class_name PlayerHUD
extends Control

## HUD for displaying player state, health, and debug info.

@onready var health_bar: ProgressBar = $HealthBar
@onready var health_label: Label = $HealthBar/HealthLabel
@onready var state_label: Label = $StateLabel
@onready var speed_label: Label = $SpeedLabel
@onready var oxygen_bar: ProgressBar = $OxygenBar
@onready var crosshair: Control = $Crosshair
@onready var view_mode_label: Label = $ViewModeLabel
@onready var debug_panel: Panel = $DebugPanel
@onready var debug_text: Label = $DebugPanel/DebugText

var player: PlayerController = null
var oxygen_system: Node = null

func setup(p: PlayerController) -> void:
	player = p

	# Connect signals
	player.health_changed.connect(_on_health_changed)
	player.state_changed.connect(_on_state_changed)
	player.view_mode_changed.connect(_on_view_mode_changed)
	player.died.connect(_on_died)
	player.respawned.connect(_on_respawned)

	# Initial update
	_on_health_changed(player.current_health, player.max_health)
	_on_state_changed("", player.current_state_name)
	_on_view_mode_changed(player.current_view_mode)

	# Hide oxygen bar initially
	oxygen_bar.visible = false

func _process(delta: float) -> void:
	if not player:
		return

	# Update speed
	var speed = player.get_velocity_horizontal()
	speed_label.text = "Speed: %.1f m/s" % speed

	# Update oxygen if diving
	if player.current_state_name == "dive":
		oxygen_bar.visible = true
		var dive_state = player.state_machine.get_state("dive")
		if dive_state:
			oxygen_bar.value = dive_state.oxygen
			oxygen_bar.max_value = dive_state.max_oxygen
	else:
		oxygen_bar.visible = false

	# Update debug info
	_update_debug_info()

func _update_debug_info() -> void:
	if not debug_panel.visible:
		return

	var debug = ""
	debug += "Position: %s\n" % str(player.global_position)
	debug += "Velocity: %s\n" % str(player.velocity)
	debug += "Grounded: %s\n" % str(player.is_grounded)
	debug += "In Water: %s\n" % str(player.is_in_water)
	debug += "Submerged: %s\n" % str(player.is_submerged)
	debug += "Can Climb: %s\n" % str(player.can_climb)
	debug += "View Mode: %s\n" % ("FP" if player.current_view_mode == PlayerController.ViewMode.FIRST_PERSON else "TP")
	debug += "Network Role: %s\n" % str(player.network_role)
	debug_text.text = debug

func _on_health_changed(current: float, max_health: float) -> void:
	health_bar.value = current
	health_bar.max_value = max_health
	health_label.text = "%.0f / %.0f" % [current, max_health]

	# Color change based on health
	if current < max_health * 0.3:
		health_bar.modulate = Color.RED
	elif current < max_health * 0.6:
		health_bar.modulate = Color.YELLOW
	else:
		health_bar.modulate = Color.GREEN

func _on_state_changed(old_state: String, new_state: String) -> void:
	state_label.text = "State: %s" % new_state.capitalize()

	# Visual feedback for state changes
	var tween = create_tween()
	state_label.modulate = Color.WHITE
	tween.tween_property(state_label, "modulate", Color.CYAN, 0.1)
	tween.tween_property(state_label, "modulate", Color.WHITE, 0.3)

func _on_view_mode_changed(mode: PlayerController.ViewMode) -> void:
	var mode_text = "First Person" if mode == PlayerController.ViewMode.FIRST_PERSON else "Third Person"
	view_mode_label.text = "View: %s" % mode_text

	# Adjust crosshair
	crosshair.visible = mode == PlayerController.ViewMode.FIRST_PERSON

func _on_died() -> void:
	var tween = create_tween()
	tween.tween_property(health_bar, "modulate", Color.DARK_RED, 0.5)

	# Show death message
	var death_label = Label.new()
	death_label.text = "YOU DIED"
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_label.add_theme_font_size_override("font_size", 48)
	death_label.modulate = Color.RED
	death_label.anchor_left = 0.3
	death_label.anchor_right = 0.7
	death_label.anchor_top = 0.4
	death_label.anchor_bottom = 0.6
	add_child(death_label)

	await get_tree().create_timer(player.respawn_time).timeout
	death_label.queue_free()

func _on_respawned() -> void:
	health_bar.modulate = Color.GREEN

	# Flash effect
	var flash = ColorRect.new()
	flash.color = Color.WHITE
	flash.anchor_right = 1.0
	flash.anchor_bottom = 1.0
	add_child(flash)

	var tween = create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.5)
	tween.tween_callback(flash.queue_free)

func toggle_debug() -> void:
	debug_panel.visible = not debug_panel.visible
