class_name StaminaComponent
extends Node

@export var maximum := 100.0
@export var drain_rate := 25.0
@export var regeneration_rate := 20.0

var current := 100.0:
	set(value):
		current = clampf(value, 0.0, maximum)
		if current <= 0.0:
			_exhausted = true
		elif current >= maximum:
			_exhausted = false

var _exhausted := false


func update(sprinting: bool, delta: float) -> void:
	current += (-drain_rate if sprinting else regeneration_rate) * delta


func can_sprint() -> bool:
	return not _exhausted


func reset() -> void:
	current = maximum
