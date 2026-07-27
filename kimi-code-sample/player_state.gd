class_name PlayerState
extends Node

## Base class for all player states.
## Each state handles its own behavior and defines valid transitions.

var controller: PlayerController
var machine: PlayerStateMachine

func enter() -> void:
	pass

func exit() -> void:
	pass

func process(delta: float) -> void:
	pass

func check_transitions() -> String:
	return ""

func _get_horizontal_speed() -> float:
	return Vector3(controller.velocity.x, 0, controller.velocity.z).length()

func _is_moving() -> bool:
	return controller.input_direction.length() > 0.1

func _should_sprint() -> bool:
	return controller.input_sprint and _is_moving() and not controller.is_crouching

func _should_crouch() -> bool:
	return controller.input_crouch

func _should_climb() -> bool:
	return controller.input_climb and controller.can_climb and not controller.is_in_water

func _should_jump() -> bool:
	return controller.input_jump and controller.is_grounded and not controller.is_crouching

func _should_swim() -> bool:
	return controller.is_in_water and not controller.is_submerged

func _should_dive() -> bool:
	return controller.is_submerged

func _is_falling() -> bool:
	return not controller.is_grounded and controller.velocity.y < 0

func _is_freefalling() -> bool:
	return _is_falling() and controller.velocity.y < -controller.freefall_threshold
