@tool
class_name AnimationConfig
extends Resource

## Configuration resource for player animations.
## Define animation sets for first and third person views.

@export_group("Animation Player")
@export var animation_player_path: NodePath = "AnimationPlayer"

@export_group("First Person Animations")
@export var fp_idle: String = "fp_idle"
@export var fp_walk: String = "fp_walk"
@export var fp_run: String = "fp_run"
@export var fp_sprint: String = "fp_sprint"
@export var fp_crouch: String = "fp_crouch"
@export var fp_crouch_walk: String = "fp_crouch_walk"
@export var fp_jump: String = "fp_jump"
@export var fp_fall: String = "fp_fall"
@export var fp_freefall: String = "fp_freefall"
@export var fp_climb: String = "fp_climb"
@export var fp_swim: String = "fp_swim"
@export var fp_dive: String = "fp_dive"
@export var fp_dead: String = "fp_dead"

@export_group("Third Person Animations")
@export var tp_idle: String = "idle"
@export var tp_walk: String = "walk"
@export var tp_run: String = "run"
@export var tp_sprint: String = "sprint"
@export var tp_crouch: String = "crouch"
@export var tp_crouch_walk: String = "crouch_walk"
@export var tp_jump: String = "jump"
@export var tp_fall: String = "fall"
@export var tp_freefall: String = "freefall"
@export var tp_climb: String = "climb"
@export var tp_swim: String = "swim"
@export var tp_dive: String = "dive"
@export var tp_dead: String = "death"

func get_animation_set(mode: PlayerController.ViewMode) -> AnimationSet:
	var set = AnimationSet.new()

	if mode == PlayerController.ViewMode.FIRST_PERSON:
		set.animations = {
			"idle": fp_idle,
			"walk": fp_walk,
			"run": fp_run,
			"sprint": fp_sprint,
			"crouch": fp_crouch,
			"crouch_walk": fp_crouch_walk,
			"jump": fp_jump,
			"fall": fp_fall,
			"freefall": fp_freefall,
			"climb": fp_climb,
			"swim": fp_swim,
			"dive": fp_dive,
			"dead": fp_dead
		}
	else:
		set.animations = {
			"idle": tp_idle,
			"walk": tp_walk,
			"run": tp_run,
			"sprint": tp_sprint,
			"crouch": tp_crouch,
			"crouch_walk": tp_crouch_walk,
			"jump": tp_jump,
			"fall": tp_fall,
			"freefall": tp_freefall,
			"climb": tp_climb,
			"swim": tp_swim,
			"dive": tp_dive,
			"dead": tp_dead
		}

	return set
