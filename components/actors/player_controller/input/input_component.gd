class_name InputComponent
extends Node

func get_inputs() -> InputResource:
	var input := InputResource.new()
	input.input_direction = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input.jump_pressed = Input.is_action_just_pressed("jump")
	input.sprint_pressed = Input.is_action_pressed("sprint")
	input.crouch_pressed = Input.is_action_just_pressed("crouch")
	return input
