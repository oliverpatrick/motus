extends CharacterBody3D


const SPEED = 5.0
const JUMP_VELOCITY = 4.5

@export_group("Camera Setup")
@export var camera: Camera3D
@export var camera_pivot: Node3D
@export_range(0.0, 1.0) var look_sensitivity := 0.01
@export var tilt_limit := Vector2(5, -80)

var _camera_pivot_offset: Vector3

func _ready() -> void:
	_camera_pivot_offset = camera_pivot.position

func _physics_process(delta: float) -> void:
	
	global_rotation.y = lerp_angle(global_rotation.y, camera_pivot.global_rotation.y, 8 * delta)
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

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
