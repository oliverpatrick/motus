class_name LocomotionState
extends Node

var player: PlayerController
var movement: MovementComponent
var state_machine: LocomotionStateMachine


func enter() -> void:
	pass


func exit() -> void:
	pass


func physics_update(_input: InputResource, _delta: float) -> StringName:
	return &""


func grounded_state(input: InputResource, allow_crouch_press := true) -> StringName:
	if movement.crouched or allow_crouch_press and input.crouch_pressed:
		return &"Crouch"
	var magnitude := input.input_direction.length()
	if is_zero_approx(magnitude):
		return &"Idle"
	if input.sprint_pressed and state_machine.stamina.can_sprint():
		return &"Sprint"
	return &"Walk" if magnitude < movement.walk_threshold else &"Run"
