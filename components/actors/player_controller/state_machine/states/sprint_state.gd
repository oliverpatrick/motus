extends LocomotionState


func physics_update(input: InputResource, delta: float) -> StringName:
	if not player.is_on_floor():
		return &"Fall"
	if input.jump_pressed:
		return &"Jump"
	if not state_machine.stamina.can_sprint():
		return &"Run"
	movement.move(input.input_direction, movement.sprint_speed, delta)
	return grounded_state(input)
