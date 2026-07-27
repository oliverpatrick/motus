class_name PlayerStateMachine
extends Node

## Comprehensive state machine for player controller.
## States: idle, walk, run, sprint, crouch, jump, climb, fall, freefall, swim, dive, dead

signal state_changed(old_state: String, new_state: String)

var controller: PlayerController
var states: Dictionary = {}
var current_state: PlayerState = null
var previous_state: PlayerState = null

func setup_states() -> void:
	# Register all states
	_register_state("idle", IdleState.new())
	_register_state("walk", WalkState.new())
	_register_state("run", RunState.new())
	_register_state("sprint", SprintState.new())
	_register_state("crouch", CrouchState.new())
	_register_state("jump", JumpState.new())
	_register_state("climb", ClimbState.new())
	_register_state("fall", FallState.new())
	_register_state("freefall", FreefallState.new())
	_register_state("swim", SwimState.new())
	_register_state("dive", DiveState.new())
	_register_state("dead", DeadState.new())

	# Set initial state
	change_state("idle")

func _register_state(name: String, state: PlayerState) -> void:
	state.name = name
	state.machine = self
	state.controller = controller
	states[name] = state
	add_child(state)

func change_state(new_state_name: String) -> void:
	if not states.has(new_state_name):
		push_error("State '%s' not found!" % new_state_name)
		return

	if current_state:
		current_state.exit()
		previous_state = current_state

	var old_name = current_state.name if current_state else ""
	current_state = states[new_state_name]
	current_state.enter()

	state_changed.emit(old_name, new_state_name)

func process_state(delta: float) -> void:
	if not current_state:
		return

	current_state.process(delta)

	# Check transitions
	var next_state = current_state.check_transitions()
	if next_state and next_state != current_state.name:
		change_state(next_state)

func get_state(state_name: String) -> PlayerState:
	return states.get(state_name)

func get_current_state_name() -> String:
	return current_state.name if current_state else ""
