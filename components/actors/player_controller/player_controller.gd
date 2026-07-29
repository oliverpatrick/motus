class_name PlayerController extends CharacterBody3D

@onready var input_component: InputComponent = $Components/InputComponent
@onready var locomotion_state_machine: LocomotionStateMachine = $LocomotionStateMachine
@onready var health: HealthComponent = $Components/HealthComponent
@onready var stamina: StaminaComponent = $Components/StaminaComponent
@onready var equipment: EquipmentComponent = $Components/EquipmentComponent
@onready var animation_component: PlayerAnimationComponent = $Components/AnimationComponent
@onready var player_hud = $Visuals/PlayerHUD
@onready var weapon_wheel: WeaponWheel = $Visuals/PlayerHUD/WeaponWheel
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
	else:
		player_name_label.text = display_name
		_announce_join()


func _physics_process(delta: float) -> void:
	locomotion_state_machine.update(input_component.get_inputs(), delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot") and equipment.selected_slot == 0 and not weapon_wheel.is_open and locomotion_state_machine.current_state_name != &"Death" and not animation_component.is_punching:
		animation_component.request_punch()
		get_viewport().set_input_as_handled()


func begin_death() -> void:
	if is_multiplayer_authority():
		player_hud.set_erased_visible(true)


func respawn() -> void:
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	health.reset()
	stamina.reset()
	player_hud.set_erased_visible(false)


func _announce_join() -> void:
	if is_multiplayer_authority() or _join_announced or display_name.is_empty():
		return
	_join_announced = true
	NetworkManager.player_joined.emit(display_name)


func _on_health_died() -> void:
	var shown_name := display_name if not display_name.is_empty() else "Player %s" % get_multiplayer_authority()
	NetworkManager.player_died.emit(shown_name)
	if is_multiplayer_authority():
		locomotion_state_machine.kill()
