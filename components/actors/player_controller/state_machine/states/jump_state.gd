extends LocomotionState


func enter() -> void:
	movement.set_crouched(false)
	player.velocity.y = movement.jump_velocity


func physics_update(input: InputResource, delta: float) -> StringName:
	movement.apply_air_movement(input.input_direction, delta)
	movement.apply_gravity(delta)
	return &"Fall" if player.velocity.y <= 0.0 else &""
