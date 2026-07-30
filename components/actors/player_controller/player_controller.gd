class_name PlayerController extends CharacterBody3D

const DRINKING_STATES := [&"Idle", &"Walk", &"Run"]

@export_range(0.0, 100.0, 0.5) var healing_rate := 10.0

@onready var input_component: InputComponent = $Components/InputComponent
@onready var locomotion_state_machine: LocomotionStateMachine = $LocomotionStateMachine
@onready var health: HealthComponent = $Components/HealthComponent
@onready var stamina: StaminaComponent = $Components/StaminaComponent
@onready var equipment: EquipmentComponent = get_node_or_null("Components/EquipmentComponent") as EquipmentComponent
@onready var animation_component: PlayerAnimationComponent = $Components/AnimationComponent
@onready var player_hud = $Visuals/PlayerHUD
@onready var weapon_wheel: WeaponWheel = get_node_or_null("Visuals/PlayerHUD/WeaponWheel") as WeaponWheel
@onready var player_tag: Node3D = $CharacterMesh/PlayerTag
@onready var player_name_label: Label3D = $CharacterMesh/PlayerTag/Name

var display_name := "":
	set(value):
		display_name = value
		if is_node_ready():
			player_name_label.text = value
			_announce_join()

var _spawn_transform := Transform3D.IDENTITY
var _join_announced := false


func _ready() -> void:
	var authority := is_multiplayer_authority()
	set_physics_process(authority)
	set_process_unhandled_input(authority)
	player_hud.visible = authority
	player_tag.visible = not authority
	health.died.connect(_on_health_died)
	_spawn_transform = global_transform
	if authority:
		display_name = Steam.getPersonaName() if NetworkManager.steam_available else "Player %s" % multiplayer.get_unique_id()
		_announce_join()
	else:
		player_name_label.text = display_name


func _physics_process(delta: float) -> void:
	if player_hud.is_pause_open():
		if locomotion_state_machine.current_state_name == &"Death":
			locomotion_state_machine.update(InputResource.new(), delta)
		return
	var input := input_component.get_inputs()
	_update_drinking(input, delta)
	locomotion_state_machine.update(input, delta)
	if animation_component.is_drinking and locomotion_state_machine.current_state_name not in DRINKING_STATES:
		animation_component.request_drinking(false)


func _unhandled_input(event: InputEvent) -> void:
	if equipment == null or weapon_wheel == null or player_hud.is_pause_open():
		return
	var weapon := equipment.selected_weapon()
	if event.is_action_pressed("shoot") and weapon and weapon.category == 0 and not weapon_wheel.is_open and locomotion_state_machine.current_state_name not in [&"Sprint", &"Death"] and not animation_component.is_punching and not animation_component.is_drinking:
		animation_component.request_punch()
		get_viewport().set_input_as_handled()


func begin_death() -> void:
	if is_multiplayer_authority():
		if animation_component.is_drinking:
			animation_component.request_drinking(false)
		player_hud.set_erased_visible(true)


func respawn() -> void:
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	health.reset()
	stamina.reset()
	player_hud.set_erased_visible(false)


func _announce_join() -> void:
	if not is_multiplayer_authority() or get_multiplayer_authority() == 1 or _join_announced or display_name.is_empty():
		return
	_join_announced = true
	NetworkManager.notify_session("%s joined" % display_name)


func _on_health_died() -> void:
	var shown_name := display_name if not display_name.is_empty() else "Player %s" % get_multiplayer_authority()
	if is_multiplayer_authority():
		NetworkManager.notify_session("%s was erased" % shown_name)
		locomotion_state_machine.kill()


func _update_drinking(input: InputResource, delta: float) -> void:
	if not animation_component.is_drinking:
		if Input.is_action_just_pressed("consumable") and locomotion_state_machine.current_state_name in DRINKING_STATES and not animation_component.is_punching and health.current < health.maximum:
			animation_component.request_drinking(true)
		else:
			return
	if not Input.is_action_pressed("consumable") or locomotion_state_machine.current_state_name not in DRINKING_STATES or health.current >= health.maximum:
		animation_component.request_drinking(false)
		return
	input.jump_pressed = false
	input.sprint_pressed = false
	input.crouch_pressed = false
	health.heal(healing_rate * delta)
	if health.current >= health.maximum:
		animation_component.request_drinking(false)
