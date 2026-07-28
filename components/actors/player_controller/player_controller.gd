## Networked player character with mouse-look camera, gravity, jumping, and animation blending.
class_name PlayerController extends CharacterBody3D

@export_group("Movement")
@export var move_speed: float = 4.0
@export var acceleration: float = 10.0
@export var jump_force: float = 8.0

@export_group("Camera Setup")
@export var camera: Camera3D
@export var camera_pivot: Node3D
@export_range(0.0, 1.0) var look_sensitivity := 0.01
@export var tilt_limit := Vector2(5, -80)

@onready var character: Node3D = $Character
@onready var animation_tree: AnimationTree = $Character/AnimationTree
@onready var ground_ray: RayCast3D = $GroundRay
@onready var player_name_label: Label3D = $PlayerTag/Name

@onready var footstep_sound: AudioStreamPlayer3D = $Sounds/FootstepSound
@onready var landing_sound: AudioStreamPlayer3D = $Sounds/LandingSound

@onready var state_machine: AnimationNodeStateMachinePlayback = animation_tree.get("parameters/playback")

var net_is_grounded: bool
var steam_name := ""

var _gravity: float = 0.0
var _last_step: int = -1
var _was_grounded: bool = true

var _camera_pivot_offset: Vector3
var _network_transform := Transform3D.IDENTITY
var _network_velocity := Vector3.ZERO

# PUBLIC METHODS

## Helper method used by AnimationTree
func is_near_ground() -> bool:
	return ground_ray.is_colliding()

## Helper method used by AnimationTree
func is_moving() -> bool:
	return abs(velocity.x) > 1 || abs(velocity.z) > 1

# NODE METHODS

func _enter_tree() -> void:
	if String(name).is_valid_int():
		set_multiplayer_authority(String(name).to_int())

func _ready() -> void:
	_camera_pivot_offset = camera_pivot.position
	player_name_label.hide()

	if is_multiplayer_authority():
		SceneContext.local_player = self
		camera.current = true
		if NetworkManager.active_transport == &"steam":
			var game := SceneContext.third_person_game
			if multiplayer.is_server():
				game._accept_player_name(multiplayer.get_unique_id(), Steam.getPersonaName())
			else:
				game._submit_player_name.rpc_id(1, Steam.getPersonaName())
	else:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		camera.current = false
	_network_transform = global_transform

func _apply_player_name(player_name: String) -> void:
	steam_name = player_name
	player_name_label.text = player_name
	player_name_label.visible = NetworkManager.active_transport == &"steam" and not is_multiplayer_authority() and not player_name.is_empty()

func _exit_tree() -> void:
	if SceneContext.local_player == self:
		SceneContext.local_player = null

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		global_transform = global_transform.interpolate_with(_network_transform, minf(delta * 12.0, 1.0))
		velocity = _network_velocity
		return

	# Body yaw follows the camera. Applied in physics process so the rotation change
	# is correctly picked up by physics interpolation.
	global_rotation.y = lerp_angle(global_rotation.y, camera_pivot.global_rotation.y, 8 * delta)

	_gravity += 25.0 * delta
	if is_on_floor() and _gravity > 0:
		_gravity = 0.0

	if is_on_floor() and Input.is_action_just_pressed("jump"):
		_gravity = -jump_force
		_request_jump()

	var desired_velocity := _get_desired_velocity()
	var current_horizontal := Vector3(velocity.x, 0, velocity.z)

	var new_velocity := current_horizontal.lerp(desired_velocity, minf(acceleration * delta, 1.0))
	new_velocity.y = -_gravity

	velocity = new_velocity
	move_and_slide()

	net_is_grounded = is_on_floor()
	_publish_state()

func _process(delta: float) -> void:
	# Animation - blend position in local space
	var local_vel := global_transform.basis.inverse() * Vector3(velocity.x, 0, velocity.z)

	var target_blend := Vector2(local_vel.x, -local_vel.z) / move_speed
	var last_blend: Vector2 = animation_tree.get("parameters/Locomotion/blend_position")

	animation_tree.set("parameters/Locomotion/blend_position", lerp(last_blend, target_blend, delta * 8))

	if local_vel.length_squared() > 4:
		_play_footsteps(local_vel.length() / move_speed)

	var is_grounded := ground_ray.is_colliding()
	if is_grounded != _was_grounded:
		_was_grounded = is_grounded
		if is_grounded:
			_play_landing_sound()

	# Update camera position. Camera pivot is set as "top level" with disabled physics interpolation
	# so it does not inherit player transform changes. This way camera is smooth and camera rotation
	# input is not fighting with player's physics interpolation.
	if is_multiplayer_authority():
		camera_pivot.global_position = get_global_transform_interpolated().origin + _camera_pivot_offset

func _input(event: InputEvent) -> void:
	if not is_multiplayer_authority():
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventMouseMotion:
		# Horizontal mouse -> rotate the camera pivot (body follows it in physics process)
		camera_pivot.rotation.y -= event.screen_relative.x * look_sensitivity * 0.01

		# Vertical mouse -> tilt the camera pivot
		camera_pivot.rotation.x -= event.screen_relative.y * look_sensitivity * 0.01
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(tilt_limit.y), deg_to_rad(tilt_limit.x))

func _request_jump() -> void:
	play_jump()
	if not multiplayer.has_multiplayer_peer():
		return
	if multiplayer.is_server():
		_receive_jump.rpc()
	else:
		_submit_jump.rpc_id(1)

func play_jump() -> void:
	state_machine.travel("Jump")
	footstep_sound.volume_linear = 0.3
	footstep_sound.play()

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _submit_state(new_transform: Transform3D, new_velocity: Vector3, grounded: bool) -> void:
	if not multiplayer.is_server():
		return
	_apply_network_state(new_transform, new_velocity, grounded)
	_receive_state.rpc(new_transform, new_velocity, grounded)

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _receive_state(new_transform: Transform3D, new_velocity: Vector3, grounded: bool) -> void:
	if multiplayer.get_remote_sender_id() != 1 or is_multiplayer_authority():
		return
	_apply_network_state(new_transform, new_velocity, grounded)

@rpc("authority", "call_remote", "reliable")
func _submit_jump() -> void:
	if not multiplayer.is_server():
		return
	play_jump()
	_receive_jump.rpc()

@rpc("any_peer", "call_remote", "reliable")
func _receive_jump() -> void:
	if multiplayer.get_remote_sender_id() != 1 or is_multiplayer_authority():
		return
	play_jump()

func _publish_state() -> void:
	if not multiplayer.has_multiplayer_peer():
		return
	if multiplayer.is_server():
		_receive_state.rpc(global_transform, velocity, net_is_grounded)
	else:
		_submit_state.rpc_id(1, global_transform, velocity, net_is_grounded)

func _apply_network_state(new_transform: Transform3D, new_velocity: Vector3, grounded: bool) -> void:
	_network_transform = new_transform
	_network_velocity = new_velocity
	net_is_grounded = grounded

# PRIVATE METHODS

func _get_desired_velocity() -> Vector3:
	var move := Vector3.ZERO

	move.x = Input.get_axis("move_left", "move_right")
	move.z = Input.get_axis("move_forward", "move_back")
	move = move.limit_length(1.0)

	# Movement relative to character facing direction
	move = move.rotated(Vector3.UP, global_rotation.y)

	return move * move_speed

func _play_footsteps(normalized_speed: float) -> void:
	var length := state_machine.get_current_length()
	if length <= 0:
		return

	# Derive a 0/1 step index from animation progress to trigger sound at each foot strike.
	var play_position := state_machine.get_current_play_position()
	var step := int(play_position / length * 2) % 2

	if step != _last_step:
		_last_step = step
		print(normalized_speed)
		footstep_sound.volume_linear = maxf(normalized_speed - 0.8, 0.0)
		footstep_sound.play()

func _play_landing_sound() -> void:
	var distance := ground_ray.global_position.distance_to(ground_ray.get_collision_point())
	if distance > 0.2:
		# Still quite far from the ground, wait a bit
		await get_tree().create_timer(0.1 * distance).timeout

	landing_sound.play()
