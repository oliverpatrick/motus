extends LocomotionState

const RESPAWN_DELAY := 5.0

var _elapsed := 0.0


func enter() -> void:
	_elapsed = 0.0
	player.velocity = Vector3.ZERO
	player.begin_death()


func physics_update(_input: InputResource, delta: float) -> StringName:
	_elapsed += delta
	if _elapsed < RESPAWN_DELAY:
		return &""
	player.respawn()
	return &"Idle"
