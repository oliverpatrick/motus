class_name AnimationSet
extends RefCounted

## Runtime animation mapping for a specific view mode.

var animations: Dictionary = {}

func get_animation(state_name: String) -> String:
	# Map states to specific animations
	var mapping = {
		"idle": "idle",
		"walk": "walk",
		"run": "run",
		"sprint": "sprint",
		"crouch": "crouch",
		"jump": "jump",
		"fall": "fall",
		"freefall": "freefall",
		"climb": "climb",
		"swim": "swim",
		"dive": "dive",
		"dead": "dead"
	}

	var anim_key = mapping.get(state_name, "idle")

	# Special case: crouch + moving
	if state_name == "crouch":
		var controller = Engine.get_main_loop().current_scene.get_node_or_null("PlayerController")
		if controller and controller.get_velocity_horizontal() > 0.1:
			anim_key = "crouch_walk"

	return animations.get(anim_key, "")
