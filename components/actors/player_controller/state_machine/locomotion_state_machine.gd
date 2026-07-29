class_name LocomotionStateMachine
extends Node

@export var player: PlayerController
@export var movement: MovementComponent
@export var initial_state: LocomotionState

var current_state_name: StringName
var _current_state: LocomotionState
var _states := {}


func _ready() -> void:
	for child in get_children():
		if child is LocomotionState:
			child.player = player
			child.movement = movement
			child.state_machine = self
			_states[StringName(child.name)] = child
	if initial_state:
		_transition_to(StringName(initial_state.name))


func update(input: InputResource, delta: float) -> void:
	if _current_state == null:
		return
	var next_state := _current_state.physics_update(input, delta)
	if not next_state.is_empty() and next_state != current_state_name:
		_transition_to(next_state)
	player.move_and_slide()


func _transition_to(next_state: StringName) -> void:
	var state := _states.get(next_state) as LocomotionState
	if state == null:
		push_error("Unknown locomotion state: %s" % next_state)
		return
	if _current_state:
		_current_state.exit()
	_current_state = state
	current_state_name = next_state
	_current_state.enter()
