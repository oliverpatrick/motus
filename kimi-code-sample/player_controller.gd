@tool
class_name PlayerController
extends CharacterBody3D

## A robust networked player controller with toggleable first/third person views,
## configurable animation sets, and a comprehensive state machine.
## 
## Supports: Walk, Run, Sprint, Crouch, Jump, Climb, Fall, Freefall, Swim, Dive, Dead
## Network: MultiplayerSynchronizer compatible with Godot 4.x multiplayer

# ═══════════════════════════════════════════════════════════════
# SIGNALS
# ═══════════════════════════════════════════════════════════════
signal state_changed(old_state: String, new_state: String)
signal view_mode_changed(mode: ViewMode)
signal health_changed(current: float, max_health: float)
signal died()
signal respawned()

# ═══════════════════════════════════════════════════════════════
# ENUMS
# ═══════════════════════════════════════════════════════════════
enum ViewMode { FIRST_PERSON, THIRD_PERSON }
enum NetworkRole { AUTHORITY, PUPPET, PREDICTED }

# ═══════════════════════════════════════════════════════════════
# EXPORT VARIABLES - Movement
# ═══════════════════════════════════════════════════════════════
@export_group("Movement Speeds")
@export var walk_speed: float = 3.5
@export var run_speed: float = 6.0
@export var sprint_speed: float = 9.0
@export var crouch_speed: float = 1.5
@export var climb_speed: float = 2.5
@export var swim_speed: float = 3.0
@export var dive_speed: float = 2.0
@export var freefall_speed: float = 15.0

@export_group("Movement Physics")
@export var acceleration: float = 8.0
@export var deceleration: float = 10.0
@export var air_acceleration: float = 3.0
@export var air_deceleration: float = 2.0
@export var rotation_speed: float = 12.0
@export var jump_force: float = 8.0
@export var gravity_multiplier: float = 1.5
@export var crouch_height: float = 1.0
@export var stand_height: float = 1.8
@export var crouch_transition_speed: float = 8.0

@export_group("Camera")
@export var mouse_sensitivity: float = 0.002
@export var fp_camera_height: float = 1.6
@export var tp_camera_distance: float = 4.0
@export var tp_camera_height: float = 1.8
@export var tp_min_distance: float = 1.5
@export var tp_max_distance: float = 8.0
@export var camera_collision_radius: float = 0.3
@export var fov_walk: float = 75.0
@export var fov_run: float = 80.0
@export var fov_sprint: float = 90.0
@export var fov_transition_speed: float = 5.0

@export_group("Health")
@export var max_health: float = 100.0
@export var respawn_time: float = 3.0

@export_group("Environment Detection")
@export var ground_check_distance: float = 0.1
@export var climb_check_distance: float = 0.5
@export var climb_height_check: float = 2.0
@export var water_check_offset: float = 0.5
@export var freefall_threshold: float = 10.0
@export var fall_damage_threshold: float = 15.0
@export var fall_damage_multiplier: float = 5.0

@export_group("Network")
@export var network_role: NetworkRole = NetworkRole.AUTHORITY
@export var prediction_buffer_size: int = 32
@export var reconciliation_threshold: float = 0.1

@export_group("References")
@export var animation_config: AnimationConfig
@export var visual_mesh: NodePath
@export var fp_mesh: NodePath
@export var tp_mesh: NodePath

# ═══════════════════════════════════════════════════════════════
# INTERNAL VARIABLES
# ═══════════════════════════════════════════════════════════════
var current_health: float = max_health
var current_speed: float = walk_speed
var current_fov: float = fov_walk
var is_crouching: bool = false
var is_sprinting: bool = false
var is_grounded: bool = false
var is_in_water: bool = false
var is_submerged: bool = false
var is_climbing: bool = false
var can_climb: bool = false
var vertical_velocity: float = 0.0
var camera_pitch: float = 0.0
var camera_yaw: float = 0.0
var target_camera_distance: float = tp_camera_distance

# State Machine
var state_machine: PlayerStateMachine
var current_state_name: String = "idle"

# View Mode
var current_view_mode: ViewMode = ViewMode.THIRD_PERSON

# Input
var input_direction: Vector3 = Vector3.ZERO
var input_jump: bool = false
var input_crouch: bool = false
var input_sprint: bool = false
var input_climb: bool = false

# Components
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var ground_check: RayCast3D = $GroundCheck
@onready var climb_check: RayCast3D = $ClimbCheck
@onready var water_check: Area3D = $WaterCheck
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var multiplayer_sync: MultiplayerSynchronizer = $MultiplayerSynchronizer

# Network
var network_buffer: Array[Dictionary] = []
var last_processed_input: int = 0
var server_state: Dictionary = {}
var pending_inputs: Array[Dictionary] = []

# Animation
var animation_player: AnimationPlayer
var current_animation_set: AnimationSet

# ═══════════════════════════════════════════════════════════════
# GODOT LIFECYCLE
# ═══════════════════════════════════════════════════════════════
func _ready() -> void:
	_setup_components()
	_setup_state_machine()
	_setup_camera()
	_setup_networking()
	_setup_animation()

	if current_health <= 0:
		current_health = max_health

	# Hide local player mesh in first person
	_update_view_mode()

func _setup_components() -> void:
	if not camera_pivot:
		camera_pivot = Node3D.new()
		camera_pivot.name = "CameraPivot"
		add_child(camera_pivot)

	if not camera:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		camera_pivot.add_child(camera)

	if not ground_check:
		ground_check = RayCast3D.new()
		ground_check.name = "GroundCheck"
		ground_check.target_position = Vector3.DOWN * ground_check_distance
		ground_check.enabled = true
		add_child(ground_check)

	if not collision_shape:
		collision_shape = CollisionShape3D.new()
		collision_shape.name = "CollisionShape3D"
		var capsule = CapsuleShape3D.new()
		capsule.height = stand_height
		capsule.radius = 0.3
		collision_shape.shape = capsule
		add_child(collision_shape)

func _setup_state_machine() -> void:
	state_machine = PlayerStateMachine.new()
	state_machine.controller = self
	state_machine.setup_states()
	state_machine.state_changed.connect(_on_state_changed)
	add_child(state_machine)

func _setup_camera() -> void:
	camera.fov = fov_walk
	camera_pivot.position.y = fp_camera_height

	# Add camera collision for third person
	var camera_collision = ShapeCast3D.new()
	camera_collision.name = "CameraCollision"
	var sphere = SphereShape3D.new()
	sphere.radius = camera_collision_radius
	camera_collision.shape = sphere
	camera.add_child(camera_collision)

func _setup_networking() -> void:
	if multiplayer_sync:
		# Configure replication
		var config = SceneReplicationConfig.new()
		config.add_property(".", "position")
		config.add_property(".", "rotation")
		config.add_property(".", "current_state_name")
		config.add_property(".", "current_health")
		multiplayer_sync.replication_config = config

		if is_multiplayer_authority():
			network_role = NetworkRole.AUTHORITY
		else:
			network_role = NetworkRole.PUPPET

func _setup_animation() -> void:
	if animation_config:
		animation_player = get_node_or_null(animation_config.animation_player_path)
		_set_animation_set(current_view_mode)

func _physics_process(delta: float) -> void:
	if current_state_name == "dead":
		return

	if is_multiplayer_authority() or network_role == NetworkRole.AUTHORITY:
		_process_authority(delta)
	elif network_role == NetworkRole.PREDICTED:
		_process_predicted(delta)
	else:
		_process_puppet(delta)

func _process_authority(delta: float) -> void:
	_gather_input()
	_process_environment_detection()
	state_machine.process_state(delta)
	_apply_movement(delta)
	_update_camera(delta)
	_update_animation(delta)
	_update_fov(delta)

	# Send state to clients
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_rpc_send_state(_get_state_snapshot())

func _process_predicted(delta: float) -> void:
	# Client-side prediction
	_gather_input()
	var input_snapshot = _get_input_snapshot()
	pending_inputs.append(input_snapshot)

	_process_environment_detection()
	state_machine.process_state(delta)
	_apply_movement(delta)
	_update_camera(delta)

	# Send input to server
	_rpc_send_input(input_snapshot)

func _process_puppet(delta: float) -> void:
	# Interpolate received state
	_interpolate_state(delta)
	_update_animation(delta)

func _input(event: InputEvent) -> void:
	if not is_multiplayer_authority() and network_role != NetworkRole.AUTHORITY:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * mouse_sensitivity
		camera_pitch -= event.relative.y * mouse_sensitivity
		camera_pitch = clamp(camera_pitch, -PI/2 + 0.1, PI/2 - 0.1)

	if event.is_action_pressed("toggle_view"):
		toggle_view_mode()

# ═══════════════════════════════════════════════════════════════
# INPUT HANDLING
# ═══════════════════════════════════════════════════════════════
func _gather_input() -> void:
	var input = Vector3.ZERO
	input.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	input.z = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")

	input_direction = input.normalized() if input.length() > 0 else Vector3.ZERO
	input_jump = Input.is_action_just_pressed("jump")
	input_crouch = Input.is_action_pressed("crouch")
	input_sprint = Input.is_action_pressed("sprint")
	input_climb = Input.is_action_pressed("climb")

func _get_input_snapshot() -> Dictionary:
	return {
		"input_direction": input_direction,
		"input_jump": input_jump,
		"input_crouch": input_crouch,
		"input_sprint": input_sprint,
		"input_climb": input_climb,
		"camera_yaw": camera_yaw,
		"camera_pitch": camera_pitch,
		"timestamp": Time.get_ticks_msec()
	}

func _get_state_snapshot() -> Dictionary:
	return {
		"position": position,
		"rotation": rotation,
		"velocity": velocity,
		"state": current_state_name,
		"health": current_health,
		"view_mode": current_view_mode,
		"timestamp": Time.get_ticks_msec()
	}

# ═══════════════════════════════════════════════════════════════
# ENVIRONMENT DETECTION
# ═══════════════════════════════════════════════════════════════
func _process_environment_detection() -> void:
	# Ground check
	ground_check.force_raycast_update()
	is_grounded = ground_check.is_colliding() and is_on_floor()

	# Water detection
	is_in_water = false
	is_submerged = false
	if water_check:
		var bodies = water_check.get_overlapping_areas()
		for body in bodies:
			if body.is_in_group("water"):
				is_in_water = true
				var water_level = body.global_position.y + water_check_offset
				if global_position.y < water_level - 0.5:
					is_submerged = true
				break

	# Climb detection
	can_climb = false
	if climb_check:
		climb_check.target_position = global_transform.basis.z * climb_check_distance
		climb_check.force_raycast_update()
		if climb_check.is_colliding():
			var hit_point = climb_check.get_collision_point()
			var height_diff = hit_point.y - global_position.y
			if height_diff > 0.5 and height_diff < climb_height_check:
				can_climb = true

# ═══════════════════════════════════════════════════════════════
# MOVEMENT APPLICATION
# ═══════════════════════════════════════════════════════════════
func _apply_movement(delta: float) -> void:
	var target_velocity = Vector3.ZERO

	# Calculate movement direction relative to camera
	if input_direction.length() > 0:
		var camera_basis = camera_pivot.global_transform.basis
		var forward = -camera_basis.z
		forward.y = 0
		forward = forward.normalized()

		var right = camera_basis.x
		right.y = 0
		right = right.normalized()

		target_velocity = (forward * input_direction.z + right * input_direction.x) * current_speed

	# Apply acceleration/deceleration
	var accel = acceleration if is_grounded else air_acceleration
	var decel = deceleration if is_grounded else air_deceleration

	if target_velocity.length() > 0:
		velocity.x = lerp(velocity.x, target_velocity.x, accel * delta)
		velocity.z = lerp(velocity.z, target_velocity.z, accel * delta)
	else:
		velocity.x = lerp(velocity.x, 0.0, decel * delta)
		velocity.z = lerp(velocity.z, 0.0, decel * delta)

	# Apply gravity or buoyancy
	if is_submerged:
		velocity.y = lerp(velocity.y, 0.0, 2.0 * delta)
	elif is_in_water:
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * gravity_multiplier * 0.3 * delta
	elif not is_grounded and not is_climbing:
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * gravity_multiplier * delta

	# Crouch height transition
	var target_height = crouch_height if is_crouching else stand_height
	var current_height = collision_shape.shape.height
	collision_shape.shape.height = lerp(current_height, target_height, crouch_transition_speed * delta)

	move_and_slide()

	# Fall damage
	if is_grounded and vertical_velocity < -fall_damage_threshold:
		var damage = abs(vertical_velocity) * fall_damage_multiplier
		take_damage(damage)

	vertical_velocity = velocity.y

# ═══════════════════════════════════════════════════════════════
# CAMERA SYSTEM
# ═══════════════════════════════════════════════════════════════
func _update_camera(delta: float) -> void:
	# Update rotation
	camera_pivot.rotation.y = camera_yaw
	camera_pivot.rotation.x = camera_pitch

	if current_view_mode == ViewMode.THIRD_PERSON:
		_update_third_person_camera(delta)
	else:
		_update_first_person_camera()

func _update_first_person_camera() -> void:
	camera.position = Vector3.ZERO
	camera.rotation = Vector3.ZERO

	# Hide first person mesh, show third person mesh for shadows
	if fp_mesh:
		var fp_node = get_node_or_null(fp_mesh)
		if fp_node:
			fp_node.visible = true
	if tp_mesh:
		var tp_node = get_node_or_null(tp_mesh)
		if tp_node:
			tp_node.visible = false

func _update_third_person_camera(delta: float) -> void:
	# Calculate desired camera position
	var camera_offset = Vector3(0, tp_camera_height, tp_camera_distance)
	var target_pos = camera_pivot.global_position + camera_pivot.global_transform.basis * camera_offset

	# Camera collision
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		camera_pivot.global_position,
		target_pos,
		0xFFFFFFFF,
		[self]
	)
	var result = space_state.intersect_ray(query)

	if result:
		var hit_distance = camera_pivot.global_position.distance_to(result.position)
		target_camera_distance = clamp(hit_distance - 0.5, tp_min_distance, tp_max_distance)
	else:
		target_camera_distance = tp_camera_distance

	# Smooth camera distance
	var current_offset = camera.position
	var target_offset = Vector3(0, tp_camera_height * 0.3, target_camera_distance)
	camera.position = lerp(current_offset, target_offset, 10.0 * delta)

	# Show third person mesh, hide first person mesh
	if fp_mesh:
		var fp_node = get_node_or_null(fp_mesh)
		if fp_node:
			fp_node.visible = false
	if tp_mesh:
		var tp_node = get_node_or_null(tp_mesh)
		if tp_node:
			tp_node.visible = true

func _update_fov(delta: float) -> void:
	var target_fov = fov_walk
	if is_sprinting:
		target_fov = fov_sprint
	elif current_speed >= run_speed:
		target_fov = fov_run

	current_fov = lerp(current_fov, target_fov, fov_transition_speed * delta)
	camera.fov = current_fov

# ═══════════════════════════════════════════════════════════════
# VIEW MODE
# ═══════════════════════════════════════════════════════════════
func toggle_view_mode() -> void:
	current_view_mode = ViewMode.FIRST_PERSON if current_view_mode == ViewMode.THIRD_PERSON else ViewMode.THIRD_PERSON
	_update_view_mode()
	view_mode_changed.emit(current_view_mode)

	if multiplayer.has_multiplayer_peer():
		_rpc_sync_view_mode(current_view_mode)

func set_view_mode(mode: ViewMode) -> void:
	current_view_mode = mode
	_update_view_mode()
	view_mode_changed.emit(current_view_mode)

func _update_view_mode() -> void:
	_set_animation_set(current_view_mode)

	if current_view_mode == ViewMode.FIRST_PERSON:
		camera.cull_mask &= ~(1 << 1)  # Hide layer 2 (TP mesh)
		camera.cull_mask |= (1 << 2)   # Show layer 3 (FP mesh)
	else:
		camera.cull_mask |= (1 << 1)   # Show layer 2
		camera.cull_mask &= ~(1 << 2)  # Hide layer 3

# ═══════════════════════════════════════════════════════════════
# ANIMATION SYSTEM
# ═══════════════════════════════════════════════════════════════
func _set_animation_set(mode: ViewMode) -> void:
	if not animation_config:
		return

	current_animation_set = animation_config.get_animation_set(mode)

func _update_animation(delta: float) -> void:
	if not animation_player or not current_animation_set:
		return

	var anim_name = current_animation_set.get_animation(current_state_name)
	if anim_name and animation_player.current_animation != anim_name:
		animation_player.play(anim_name)

	# Update animation speed based on movement
	var speed_ratio = velocity.length() / sprint_speed
	animation_player.speed_scale = clamp(speed_ratio, 0.5, 1.5)

# ═══════════════════════════════════════════════════════════════
# STATE MACHINE CALLBACKS
# ═══════════════════════════════════════════════════════════════
func _on_state_changed(old_state: String, new_state: String) -> void:
	current_state_name = new_state
	state_changed.emit(old_state, new_state)

	# Reset climbing flag when leaving climb state
	if old_state == "climb":
		is_climbing = false

# ═══════════════════════════════════════════════════════════════
# HEALTH SYSTEM
# ═══════════════════════════════════════════════════════════════
func take_damage(amount: float) -> void:
	if current_state_name == "dead":
		return

	current_health -= amount
	current_health = clamp(current_health, 0.0, max_health)
	health_changed.emit(current_health, max_health)

	if multiplayer.has_multiplayer_peer():
		_rpc_sync_health(current_health)

	if current_health <= 0:
		_die()

func heal(amount: float) -> void:
	if current_state_name == "dead":
		return

	current_health += amount
	current_health = clamp(current_health, 0.0, max_health)
	health_changed.emit(current_health, max_health)

func _die() -> void:
	state_machine.change_state("dead")
	died.emit()

	if respawn_time > 0:
		await get_tree().create_timer(respawn_time).timeout
		_respawn()

func _respawn() -> void:
	current_health = max_health
	position = Vector3.ZERO  # Set to spawn point
	velocity = Vector3.ZERO
	state_machine.change_state("idle")
	respawned.emit()

# ═══════════════════════════════════════════════════════════════
# NETWORKING RPCs
# ═══════════════════════════════════════════════════════════════
@rpc(unreliable_ordered)
func _rpc_send_state(state: Dictionary) -> void:
	if not is_multiplayer_authority():
		server_state = state

@rpc(unreliable)
func _rpc_send_input(input: Dictionary) -> void:
	if is_multiplayer_authority():
		# Server processes input
		pass

@rpc(reliable)
func _rpc_sync_view_mode(mode: ViewMode) -> void:
	current_view_mode = mode
	_update_view_mode()

@rpc(reliable)
func _rpc_sync_health(health: float) -> void:
	current_health = health
	health_changed.emit(current_health, max_health)

func _interpolate_state(delta: float) -> void:
	if server_state.is_empty():
		return

	var lerp_factor = 10.0 * delta
	position = lerp(position, server_state.get("position", position), lerp_factor)
	rotation = lerp(rotation, server_state.get("rotation", rotation), lerp_factor)

	var server_velocity = server_state.get("velocity", Vector3.ZERO)
	velocity = lerp(velocity, server_velocity, lerp_factor)

# ═══════════════════════════════════════════════════════════════
# PUBLIC API
# ═══════════════════════════════════════════════════════════════
func set_state(state_name: String) -> void:
	state_machine.change_state(state_name)

func get_state() -> String:
	return current_state_name

func is_alive() -> bool:
	return current_state_name != "dead"

func get_velocity_horizontal() -> float:
	return Vector3(velocity.x, 0, velocity.z).length()

func get_movement_direction() -> Vector3:
	return input_direction
