extends LocomotionState


func enter() -> void:
	movement.set_crouched(true)


func physics_update(input: InputResource, delta: float) -> StringName:
	if not player.is_on_floor():
		return &"Fall"
	if input.crouch_pressed and movement.set_crouched(false):
		return grounded_state(input, false)
	if input.input_direction.is_zero_approx():
		movement.stop(delta)
	else:
		movement.move(input.input_direction, movement.crouch_speed, delta)
	return &""
