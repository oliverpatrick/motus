class_name PlayerStates
extends RefCounted

# ═══════════════════════════════════════════════════════════════
# IDLE STATE
# ═══════════════════════════════════════════════════════════════
class IdleState extends PlayerState:
	func enter() -> void:
		controller.current_speed = controller.walk_speed
		controller.is_sprinting = false

	func process(delta: float) -> void:
		# Apply slight deceleration
		controller.velocity.x = lerp(controller.velocity.x, 0.0, controller.deceleration * delta)
		controller.velocity.z = lerp(controller.velocity.z, 0.0, controller.deceleration * delta)

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if controller.is_submerged:
			return "dive"
		if controller.is_in_water:
			return "swim"
		if _should_climb():
			return "climb"
		if _should_jump():
			return "jump"
		if _is_freefalling():
			return "freefall"
		if _is_falling():
			return "fall"
		if _should_crouch():
			return "crouch"
		if _should_sprint():
			return "sprint"
		if _is_moving():
			return "run" if controller.input_sprint else "walk"
		return ""

# ═══════════════════════════════════════════════════════════════
# WALK STATE
# ═══════════════════════════════════════════════════════════════
class WalkState extends PlayerState:
	func enter() -> void:
		controller.current_speed = controller.walk_speed
		controller.is_sprinting = false
		controller.is_crouching = false

	func process(delta: float) -> void:
		pass

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if controller.is_submerged:
			return "dive"
		if controller.is_in_water:
			return "swim"
		if _should_climb():
			return "climb"
		if _should_jump():
			return "jump"
		if _is_freefalling():
			return "freefall"
		if _is_falling():
			return "fall"
		if _should_crouch():
			return "crouch"
		if _should_sprint():
			return "sprint"
		if not _is_moving():
			return "idle"
		return ""

# ═══════════════════════════════════════════════════════════════
# RUN STATE
# ═══════════════════════════════════════════════════════════════
class RunState extends PlayerState:
	func enter() -> void:
		controller.current_speed = controller.run_speed
		controller.is_sprinting = false
		controller.is_crouching = false

	func process(delta: float) -> void:
		pass

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if controller.is_submerged:
			return "dive"
		if controller.is_in_water:
			return "swim"
		if _should_climb():
			return "climb"
		if _should_jump():
			return "jump"
		if _is_freefalling():
			return "freefall"
		if _is_falling():
			return "fall"
		if _should_crouch():
			return "crouch"
		if _should_sprint():
			return "sprint"
		if not _is_moving():
			return "idle"
		if _is_moving() and not controller.input_sprint:
			# Stay in run if moving but not sprinting
			pass
		return ""

# ═══════════════════════════════════════════════════════════════
# SPRINT STATE
# ═══════════════════════════════════════════════════════════════
class SprintState extends PlayerState:
	var sprint_timer: float = 0.0
	var max_sprint_time: float = 5.0
	var sprint_cooldown: float = 0.0
	var can_sprint: bool = true

	func enter() -> void:
		controller.current_speed = controller.sprint_speed
		controller.is_sprinting = true
		controller.is_crouching = false
		sprint_timer = 0.0

	func exit() -> void:
		controller.is_sprinting = false
		if sprint_timer >= max_sprint_time:
			can_sprint = false
			sprint_cooldown = 2.0

	func process(delta: float) -> void:
		if not can_sprint:
			sprint_cooldown -= delta
			if sprint_cooldown <= 0:
				can_sprint = true
			return

		sprint_timer += delta

		# Drain stamina or limit sprint duration
		if sprint_timer >= max_sprint_time:
			controller.is_sprinting = false
			controller.current_speed = controller.run_speed

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if controller.is_submerged:
			return "dive"
		if controller.is_in_water:
			return "swim"
		if _should_climb():
			return "climb"
		if _should_jump():
			return "jump"
		if _is_freefalling():
			return "freefall"
		if _is_falling():
			return "fall"
		if _should_crouch():
			return "crouch"
		if not _is_moving() or not controller.input_sprint or not can_sprint:
			return "run"
		return ""

# ═══════════════════════════════════════════════════════════════
# CROUCH STATE
# ═══════════════════════════════════════════════════════════════
class CrouchState extends PlayerState:
	func enter() -> void:
		controller.current_speed = controller.crouch_speed
		controller.is_crouching = true
		controller.is_sprinting = false

	func exit() -> void:
		controller.is_crouching = false

	func process(delta: float) -> void:
		pass

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if controller.is_submerged:
			return "dive"
		if controller.is_in_water:
			return "swim"
		if _should_climb():
			return "climb"
		if _is_freefalling():
			return "freefall"
		if _is_falling():
			return "fall"
		if not controller.input_crouch:
			# Check if we can stand up
			if _can_stand():
				return "idle" if not _is_moving() else "walk"
		if _is_moving():
			return "crouch"  # Stay crouching while moving
		return ""

	func _can_stand() -> bool:
		# Raycast up to check for obstacles
		var space_state = controller.get_world_3d().direct_space_state
		var query = PhysicsRayQueryParameters3D.create(
			controller.global_position,
			controller.global_position + Vector3.UP * controller.stand_height,
			0xFFFFFFFF,
			[controller]
		)
		var result = space_state.intersect_ray(query)
		return result.is_empty()

# ═══════════════════════════════════════════════════════════════
# JUMP STATE
# ═══════════════════════════════════════════════════════════════
class JumpState extends PlayerState:
	var jump_timer: float = 0.0
	var max_jump_time: float = 0.3
	var has_jumped: bool = false

	func enter() -> void:
		jump_timer = 0.0
		has_jumped = false
		controller.is_crouching = false

	func process(delta: float) -> void:
		jump_timer += delta

		if not has_jumped:
			controller.velocity.y = controller.jump_force
			has_jumped = true

		# Variable jump height - cut velocity if button released early
		if not controller.input_jump and controller.velocity.y > 0:
			controller.velocity.y *= 0.5

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if controller.is_submerged:
			return "dive"
		if controller.is_in_water:
			return "swim"
		if _should_climb():
			return "climb"
		if _is_freefalling():
			return "freefall"
		if controller.velocity.y < 0:
			return "fall"
		if controller.is_grounded and jump_timer > 0.1:
			return "idle" if not _is_moving() else "walk"
		return ""

# ═══════════════════════════════════════════════════════════════
# CLIMB STATE
# ═══════════════════════════════════════════════════════════════
class ClimbState extends PlayerState:
	var climb_progress: float = 0.0
	var climb_start_pos: Vector3
	var climb_end_pos: Vector3
	var is_mantling: bool = false

	func enter() -> void:
		controller.is_climbing = true
		controller.is_crouching = false
		controller.is_sprinting = false
		controller.current_speed = controller.climb_speed
		climb_progress = 0.0

		# Calculate climb positions
		climb_start_pos = controller.global_position
		var climb_direction = -controller.global_transform.basis.z
		climb_end_pos = climb_start_pos + climb_direction * 0.5
		climb_end_pos.y += 1.5  # Mantle up

	func exit() -> void:
		controller.is_climbing = false

	func process(delta: float) -> void:
		if is_mantling:
			climb_progress += delta * 2.0
			controller.global_position = climb_start_pos.lerp(climb_end_pos, climb_progress)

			if climb_progress >= 1.0:
				is_mantling = false
				controller.velocity = Vector3.ZERO
		else:
			# Ladder-style climbing
			var climb_input = controller.input_direction.z
			controller.velocity = Vector3.UP * climb_input * controller.climb_speed

			# Allow slight horizontal movement
			controller.velocity += controller.global_transform.basis.x * controller.input_direction.x * controller.climb_speed * 0.3

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if controller.is_submerged:
			return "dive"
		if not controller.can_climb or not controller.input_climb:
			if controller.is_grounded:
				return "idle" if not _is_moving() else "walk"
			else:
				return "fall"
		return ""

# ═══════════════════════════════════════════════════════════════
# FALL STATE
# ═══════════════════════════════════════════════════════════════
class FallState extends PlayerState:
	func enter() -> void:
		controller.is_crouching = false
		controller.is_sprinting = false

	func process(delta: float) -> void:
		# Allow air control
		var air_control = 0.3
		if controller.input_direction.length() > 0:
			var camera_basis = controller.camera_pivot.global_transform.basis
			var forward = -camera_basis.z
			forward.y = 0
			forward = forward.normalized()
			var right = camera_basis.x
			right.y = 0
			right = right.normalized()

			var target_vel = (forward * controller.input_direction.z + right * controller.input_direction.x) * controller.walk_speed
			controller.velocity.x = lerp(controller.velocity.x, target_vel.x, air_control * delta)
			controller.velocity.z = lerp(controller.velocity.z, target_vel.z, air_control * delta)

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if controller.is_submerged:
			return "dive"
		if controller.is_in_water:
			return "swim"
		if _should_climb():
			return "climb"
		if _is_freefalling():
			return "freefall"
		if controller.is_grounded:
			return "idle" if not _is_moving() else "walk"
		return ""

# ═══════════════════════════════════════════════════════════════
# FREEFALL STATE
# ═══════════════════════════════════════════════════════════════
class FreefallState extends PlayerState:
	var freefall_timer: float = 0.0
	var parachute_deployed: bool = false

	func enter() -> void:
		controller.is_crouching = false
		controller.is_sprinting = false
		freefall_timer = 0.0
		parachute_deployed = false

	func process(delta: float) -> void:
		freefall_timer += delta

		# Terminal velocity
		var terminal_velocity = -controller.freefall_speed
		if controller.velocity.y < terminal_velocity:
			controller.velocity.y = lerp(controller.velocity.y, terminal_velocity, delta)

		# Deploy parachute with input
		if controller.input_jump and freefall_timer > 0.5 and not parachute_deployed:
			parachute_deployed = true
			controller.freefall_speed = 5.0  # Slow descent

		# Minimal air control
		var air_control = 0.1
		if controller.input_direction.length() > 0:
			var camera_basis = controller.camera_pivot.global_transform.basis
			var forward = -camera_basis.z
			forward.y = 0
			forward = forward.normalized()
			var right = camera_basis.x
			right.y = 0
			right = right.normalized()

			var target_vel = (forward * controller.input_direction.z + right * controller.input_direction.x) * controller.walk_speed * 0.5
			controller.velocity.x = lerp(controller.velocity.x, target_vel.x, air_control * delta)
			controller.velocity.z = lerp(controller.velocity.z, target_vel.z, air_control * delta)

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if controller.is_submerged:
			return "dive"
		if controller.is_in_water:
			return "swim"
		if _should_climb():
			return "climb"
		if controller.is_grounded:
			return "idle" if not _is_moving() else "walk"
		if not _is_freefalling() and controller.velocity.y < 0:
			return "fall"
		return ""

# ═══════════════════════════════════════════════════════════════
# SWIM STATE
# ═══════════════════════════════════════════════════════════════
class SwimState extends PlayerState:
	var swim_surface_timer: float = 0.0

	func enter() -> void:
		controller.current_speed = controller.swim_speed
		controller.is_crouching = false
		controller.is_sprinting = false
		swim_surface_timer = 0.0

	func process(delta: float) -> void:
		# Buoyancy - push towards surface
		var water_surface = controller.global_position
		water_surface.y += 0.5

		if controller.global_position.y < water_surface.y:
			controller.velocity.y += 2.0 * delta

		# Swim direction includes vertical
		if controller.input_direction.length() > 0:
			var camera_basis = controller.camera_pivot.global_transform.basis
			var swim_dir = Vector3.ZERO

			if controller.input_jump:
				swim_dir.y = 1.0
			elif controller.input_crouch:
				swim_dir.y = -1.0
			else:
				swim_dir.y = 0.0

			var forward = -camera_basis.z
			var right = camera_basis.x
			swim_dir += forward * controller.input_direction.z
			swim_dir += right * controller.input_direction.x
			swim_dir = swim_dir.normalized()

			controller.velocity = lerp(controller.velocity, swim_dir * controller.swim_speed, 3.0 * delta)
		else:
			controller.velocity = lerp(controller.velocity, Vector3.ZERO, 2.0 * delta)

		# Oxygen system could go here

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if controller.is_submerged:
			return "dive"
		if not controller.is_in_water:
			if controller.is_grounded:
				return "idle" if not _is_moving() else "walk"
			else:
				return "fall"
		return ""

# ═══════════════════════════════════════════════════════════════
# DIVE STATE
# ═══════════════════════════════════════════════════════════════
class DiveState extends PlayerState:
	var oxygen: float = 100.0
	var max_oxygen: float = 100.0
	var oxygen_depletion_rate: float = 5.0
	var oxygen_recovery_rate: float = 20.0

	func enter() -> void:
		controller.current_speed = controller.dive_speed
		controller.is_crouching = false
		controller.is_sprinting = false

	func exit() -> void:
		pass

	func process(delta: float) -> void:
		# Deplete oxygen
		oxygen -= oxygen_depletion_rate * delta
		oxygen = clamp(oxygen, 0.0, max_oxygen)

		if oxygen <= 0:
			controller.take_damage(10.0 * delta)  # Drowning damage

		# Full 3D movement
		if controller.input_direction.length() > 0 or controller.input_jump or controller.input_crouch:
			var camera_basis = controller.camera_pivot.global_transform.basis
			var dive_dir = Vector3.ZERO

			if controller.input_jump:
				dive_dir.y = 1.0
			elif controller.input_crouch:
				dive_dir.y = -1.0

			var forward = -camera_basis.z
			var right = camera_basis.x
			dive_dir += forward * controller.input_direction.z
			dive_dir += right * controller.input_direction.x
			dive_dir = dive_dir.normalized()

			controller.velocity = lerp(controller.velocity, dive_dir * controller.dive_speed, 3.0 * delta)
		else:
			controller.velocity = lerp(controller.velocity, Vector3.ZERO, 1.0 * delta)

	func check_transitions() -> String:
		if not controller.is_alive():
			return "dead"
		if not controller.is_submerged and controller.is_in_water:
			return "swim"
		if not controller.is_in_water:
			if controller.is_grounded:
				return "idle"
			else:
				return "fall"
		return ""

# ═══════════════════════════════════════════════════════════════
# DEAD STATE
# ═══════════════════════════════════════════════════════════════
class DeadState extends PlayerState:
	var death_timer: float = 0.0

	func enter() -> void:
		controller.velocity = Vector3.ZERO
		controller.is_crouching = false
		controller.is_sprinting = false
		death_timer = 0.0

		# Ragdoll or death animation trigger
		if controller.animation_player:
			controller.animation_player.play("death")

	func process(delta: float) -> void:
		death_timer += delta
		controller.velocity = Vector3.ZERO

	func check_transitions() -> String:
		# Death is final until respawn
		return ""
