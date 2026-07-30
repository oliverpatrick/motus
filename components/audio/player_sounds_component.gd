class_name PlayerSoundsComponent
extends Node

const STEP_INTERVALS := {
	&"Crouch": 0.60,
	&"Walk": 0.50,
	&"Run": 0.36,
	&"Sprint": 0.27,
}
const AIR_STATES := [&"Jump", &"Fall"]
const GROUND_STATES := [&"Idle", &"Walk", &"Run", &"Sprint", &"Crouch"]

@export var player: PlayerController
@export var state_machine: LocomotionStateMachine

@onready var footsteps: AudioStreamPlayer = %Footsteps
@onready var jump: AudioStreamPlayer3D = %Jump
@onready var landing: AudioStreamPlayer3D = %Landing
@onready var punch_impact: AudioStreamPlayer3D = %PunchImpact

var _previous_state: StringName
var _step_elapsed := 0.0
func _ready() -> void:
	_previous_state = state_machine.current_state_name


func _process(delta: float) -> void:
	var state := state_machine.current_state_name
	if state != _previous_state:
		var was_moving := STEP_INTERVALS.has(_previous_state)
		if state == &"Jump":
			jump.play()
		elif _previous_state in AIR_STATES and state in GROUND_STATES:
			landing.play()
		if STEP_INTERVALS.has(state) and not was_moving:
			_play_footstep()
		elif not STEP_INTERVALS.has(state):
			_step_elapsed = 0.0
		_previous_state = state

	if not STEP_INTERVALS.has(state) or _horizontal_speed() < 0.1:
		_step_elapsed = 0.0
		return
	_step_elapsed += delta
	if _step_elapsed >= STEP_INTERVALS[state]:
		_step_elapsed = 0.0
		_play_footstep()


func _horizontal_speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func _play_footstep() -> void:
	if player.is_multiplayer_authority():
		footsteps.play()


@rpc("authority", "call_local", "unreliable")
func play_damage(with_impact: bool) -> void:
	jump.play()
	if with_impact:
		punch_impact.play()
