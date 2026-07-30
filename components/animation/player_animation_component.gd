class_name PlayerAnimationComponent
extends Node

signal punch_started(index: int)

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
@export var stamina: StaminaComponent
@export var animation_tree: AnimationTree
@export_range(0.0, 120.0, 0.5) var idle_look_delay := 10.0

@onready var playback: AnimationNodeStateMachinePlayback = animation_tree["parameters/Locomotion/playback"]

var _tree_state := &""
var _previous_locomotion_state := &""
var _pending_ground_state := &"Idle"
var _landing := false
var is_punching := false
var is_drinking := false
var _next_punch := 0
var _idle_elapsed := 0.0
var _idle_look_remaining := 0.0


func _ready() -> void:
	_previous_locomotion_state = state_machine.current_state_name
	animation_tree.animation_finished.connect(_on_animation_finished)
	_travel(TREE_STATES.get(_previous_locomotion_state, &"Idle"))


func _process(delta: float) -> void:
	var blend := Vector2(movement.animation_direction.x, -movement.animation_direction.y)
	animation_tree["parameters/Locomotion/Locomotion/BlendSpace/blend_position"] = blend
	animation_tree["parameters/Locomotion/Crouch/blend_position"] = blend
	_update_idle_animations(delta)
	_update_tree_state()


func request_punch() -> void:
	play_punch.rpc(_next_punch)
	_next_punch = 1 - _next_punch


func request_drinking(value: bool) -> void:
	set_drinking.rpc(value)


@rpc("authority", "call_local", "reliable")
func set_drinking(value: bool) -> void:
	if is_drinking == value:
		return
	is_drinking = value
	animation_tree["parameters/Drink/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE if value else AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT


@rpc("authority", "call_local", "reliable")
func play_punch(index: int) -> void:
	if index < 0 or index > 1 or state_machine.current_state_name in [&"Sprint", &"Death"]:
		return
	var animation_name := &"Punch_Jab" if index == 0 else &"Punch_Cross"
	if not animation_tree.has_animation(animation_name):
		return
	is_punching = true
	punch_started.emit(index)
	animation_tree["parameters/%s/request" % ("PunchJab" if index == 0 else "PunchCross")] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE


@rpc("authority", "call_local", "reliable")
func play_hit(animation_name: StringName) -> void:
	if animation_name not in [&"Hit_Chest", &"Hit_Head"] or state_machine.current_state_name == &"Death":
		return
	animation_tree["parameters/%s/request" % ("HitHead" if animation_name == &"Hit_Head" else "HitChest")] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE


func _update_idle_animations(delta: float) -> void:
	var idle := state_machine.current_state_name == &"Idle"
	var tired := idle and stamina.is_exhausted()
	if not idle or tired:
		_idle_elapsed = 0.0
		_idle_look_remaining = 0.0
	elif _idle_look_remaining > 0.0:
		_idle_look_remaining = maxf(_idle_look_remaining - delta, 0.0)
		if is_zero_approx(_idle_look_remaining):
			_idle_elapsed = 0.0
	else:
		_idle_elapsed += delta
		if _idle_elapsed >= idle_look_delay:
			_idle_look_remaining = animation_tree.get_animation(&"Idle_LookAround").length
	animation_tree["parameters/IdleLook/blend_amount"] = 1.0 if _idle_look_remaining > 0.0 else 0.0
	animation_tree["parameters/IdleTired/blend_amount"] = 1.0 if tired else 0.0


func _update_tree_state(force := false) -> void:
	var locomotion_state := state_machine.current_state_name
	animation_tree["parameters/Locomotion/Locomotion/TimeScale/scale"] = 0.65 if locomotion_state == &"Walk" else 1.0
	if not force and locomotion_state == _previous_locomotion_state:
		return
	if locomotion_state == &"Death":
		is_punching = false
		_landing = false
		_travel(&"Death")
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
	elif animation_name == &"Jump_Start" and state_machine.current_state_name == &"Jump":
		_travel(&"Jump")
	elif animation_name == &"Jump_Land" and _landing:
		_landing = false
		_travel(_pending_ground_state)
