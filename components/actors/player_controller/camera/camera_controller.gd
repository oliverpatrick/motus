class_name CameraController
extends Node3D

@export var player_body: CharacterBody3D
@export var camera_pivot: Node3D
@export var third_person_camera: Camera3D
@export var first_person_camera: Camera3D
@export var character_mesh: Node3D
@export var first_person_mesh: Node3D
@export var mouse_capture_component: MouseCaptureComponent
@export var weapon_wheel: WeaponWheel
@export_range(0.0, 1.0) var look_sensitivity := 1.0
@export var tilt_limit := Vector2(5, -80)

var _first_person := false
var _invert_y := false
var _pivot_offset: Vector3

func _ready() -> void:
	var authority := is_multiplayer_authority()
	set_physics_process(authority)
	set_process_input(authority)
	third_person_camera.fov = Settings.get_value("general", "field_of_view")
	first_person_camera.fov = third_person_camera.fov
	look_sensitivity = Settings.get_value("general", "mouse_sensitivity")
	_invert_y = Settings.get_value("general", "invert_y")
	_pivot_offset = camera_pivot.position
	if authority:
		mouse_capture_component.capture_mouse()
	_set_first_person(false)

func _physics_process(delta: float) -> void:
	camera_pivot.global_position = player_body.global_position + _pivot_offset
	first_person_camera.global_transform = camera_pivot.global_transform
	player_body.global_rotation.y = camera_pivot.global_rotation.y if _first_person else lerp_angle(player_body.global_rotation.y, camera_pivot.global_rotation.y, 8.0 * delta)

func _input(event: InputEvent) -> void:
	if weapon_wheel.is_open:
		return
	if event.is_action_pressed("change_camera"):
		_set_first_person(not _first_person)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotation.y -= event.screen_relative.x * look_sensitivity * 0.5
		var vertical_direction := -1.0 if _invert_y else 1.0
		camera_pivot.rotation.x -= event.screen_relative.y * look_sensitivity * 0.5 * vertical_direction
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(tilt_limit.y), deg_to_rad(tilt_limit.x))

func _set_first_person(enabled: bool) -> void:
	_first_person = enabled
	var authority := is_multiplayer_authority()
	first_person_camera.current = authority and enabled
	third_person_camera.current = authority and not enabled
	character_mesh.visible = not authority or not enabled
	first_person_mesh.visible = authority and enabled
