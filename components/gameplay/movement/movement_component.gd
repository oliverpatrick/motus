class_name MovementComponent
extends Node

@export var player: CharacterBody3D
@export var collision_shape: CollisionShape3D
@export var walk_speed := 2.0
@export var run_speed := 5.0
@export var sprint_speed := 8.0
@export var crouch_speed := 1.5
@export var acceleration := 20.0
@export var deceleration := 24.0
@export var air_acceleration := 5.0
@export var jump_velocity := 4.5
@export var gravity := 9.8
@export_range(0.0, 1.0) var walk_threshold := 0.65
@export_range(0.1, 2.0) var crouch_height := 1.0

var crouched := false:
	set(value):
		crouched = value
		_apply_crouch_shape()
var animation_direction := Vector2.ZERO

var _standing_height := 1.8
var _standing_position_y := 0.9


func _ready() -> void:
	var capsule := collision_shape.shape as CapsuleShape3D
	if capsule:
		_standing_height = capsule.height
	_standing_position_y = collision_shape.position.y
	_apply_crouch_shape()


func move(input_direction: Vector2, speed: float, delta: float) -> void:
	animation_direction = input_direction.normalized()
	var direction := (player.global_basis * Vector3(input_direction.x, 0.0, input_direction.y)).normalized()
	var target := Vector2(direction.x, direction.z) * speed
	var horizontal := Vector2(player.velocity.x, player.velocity.z).move_toward(target, acceleration * delta)
	player.velocity.x = horizontal.x
	player.velocity.z = horizontal.y
	if player.is_on_floor():
		player.velocity.y = 0.0


func stop(delta: float) -> void:
	animation_direction = Vector2.ZERO
	var horizontal := Vector2(player.velocity.x, player.velocity.z).move_toward(Vector2.ZERO, deceleration * delta)
	player.velocity.x = horizontal.x
	player.velocity.z = horizontal.y
	if player.is_on_floor():
		player.velocity.y = 0.0


func apply_air_movement(input_direction: Vector2, delta: float) -> void:
	var direction := (player.global_basis * Vector3(input_direction.x, 0.0, input_direction.y)).normalized()
	var horizontal := Vector2(player.velocity.x, player.velocity.z)
	var target := Vector2(direction.x, direction.z) * run_speed
	horizontal = horizontal.move_toward(target, air_acceleration * delta)
	player.velocity.x = horizontal.x
	player.velocity.z = horizontal.y


func apply_gravity(delta: float) -> void:
	player.velocity.y -= gravity * delta


func set_crouched(enabled: bool) -> bool:
	if crouched == enabled:
		return true
	if not enabled and not _can_stand():
		return false
	crouched = enabled
	return true


func _can_stand() -> bool:
	var capsule := collision_shape.shape as CapsuleShape3D
	if capsule == null:
		return true
	var standing_shape := CapsuleShape3D.new()
	standing_shape.radius = capsule.radius
	standing_shape.height = _standing_height
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing_shape
	query.transform = Transform3D(collision_shape.global_basis, collision_shape.global_position + Vector3.UP * ((_standing_height - crouch_height) * 0.5))
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _apply_crouch_shape() -> void:
	if not is_node_ready():
		return
	var capsule := collision_shape.shape as CapsuleShape3D
	if capsule == null:
		return
	var height := crouch_height if crouched else _standing_height
	capsule.height = height
	collision_shape.position.y = _standing_position_y - (_standing_height - height) * 0.5
