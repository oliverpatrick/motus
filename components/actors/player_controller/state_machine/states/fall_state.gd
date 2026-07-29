extends LocomotionState


func physics_update(input: InputResource, delta: float) -> StringName:
	if player.is_on_floor():
		return grounded_state(input)
	movement.apply_air_movement(input.input_direction, delta)
	movement.apply_gravity(delta)
	return &""
