class_name PlayerAnimationComponent
extends Node

const TREE_STATES := {
	&"Idle": &"Idle",
	&"Walk": &"Locomotion",
	&"Run": &"Locomotion",
	&"Crouch": &"Crouch",
	&"Sprint": &"Sprint",
	&"Death": &"Death",
}
const AIR_STATES := [&"Jump", &"Fall"]

@export var movement: MovementComponent
@export var state_machine: LocomotionStateMachine
@export var animation_tree: AnimationTree

@onready var playback: AnimationNodeStateMachinePlayback = animation_tree["parameters/playback"]

var _tree_state := &""
var _previous_locomotion_state := &""
var _pending_ground_state := &"Idle"
var _landing := false
var is_punching := false
var _next_punch := 0


func _ready() -> void:
	_previous_locomotion_state = state_machine.current_state_name
	animation_tree.animation_finished.connect(_on_animation_finished)
	_travel(TREE_STATES.get(_previous_locomotion_state, &"Idle"))


func _process(_delta: float) -> void:
	var blend := Vector2(movement.animation_direction.x, -movement.animation_direction.y)
	animation_tree["parameters/Locomotion/BlendSpace/blend_position"] = blend
	animation_tree["parameters/Crouch/blend_position"] = blend
	_update_tree_state()


func request_punch() -> void:
	play_punch.rpc(_next_punch)
	_next_punch = 1 - _next_punch


@rpc("authority", "call_local", "reliable")
func play_punch(index: int) -> void:
	if index < 0 or index > 1:
		return
	is_punching = true
	_travel(&"PunchJab" if index == 0 else &"PunchCross")


func _update_tree_state() -> void:
	var locomotion_state := state_machine.current_state_name
	animation_tree["parameters/Locomotion/TimeScale/scale"] = 0.65 if locomotion_state == &"Walk" else 1.0
	if locomotion_state == _previous_locomotion_state:
		return
	if locomotion_state == &"Death":
		is_punching = false
		_landing = false
		_travel(&"Death")
	elif is_punching:
		return
	elif locomotion_state == &"Jump":
		_landing = false
		_travel(&"JumpStart")
	elif locomotion_state == &"Fall":
		_landing = false
		_travel(&"Jump")
	elif TREE_STATES.has(locomotion_state):
		var target: StringName = TREE_STATES[locomotion_state]
		if _previous_locomotion_state in AIR_STATES:
			if target == &"Idle":
				_pending_ground_state = target
				_landing = true
				_travel(&"JumpLand")
			else:
				_landing = false
				_travel(target)
		elif _landing:
			_pending_ground_state = target
		else:
			_travel(target)
	_previous_locomotion_state = locomotion_state


func _travel(target: StringName) -> void:
	if target == _tree_state:
		return
	if _tree_state.is_empty():
		playback.start(target)
	else:
		playback.travel(target)
	_tree_state = target


func _on_animation_finished(animation_name: StringName) -> void:
	if animation_name in [&"Punch_Jab", &"Punch_Cross"]:
		is_punching = false
		if state_machine.current_state_name != &"Death":
			_previous_locomotion_state = &""
			_update_tree_state()
	elif animation_name == &"Jump_Start" and state_machine.current_state_name == &"Jump":
		_travel(&"Jump")
	elif animation_name == &"Jump_Land" and _landing:
		_landing = false
		_travel(_pending_ground_state)
