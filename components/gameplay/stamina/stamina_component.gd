class_name StaminaComponent
extends Node

signal changed(current: float, maximum: float)

@export var maximum := 100.0
@export var drain_rate := 25.0
@export var regeneration_rate := 20.0
@export_range(0.0, 60.0, 0.1) var recovery_delay := 5.0

var current := 100.0:
	set(value):
		var next := clampf(value, 0.0, maximum)
		if next <= 0.0:
			if current > 0.0:
				_recovery_delay_remaining = recovery_delay
			exhausted = true
		elif next >= maximum:
			exhausted = false
		if is_equal_approx(current, next):
			return
		current = next
		changed.emit(current, maximum)

var exhausted := false
var _recovery_delay_remaining := 0.0


func update(sprinting: bool, delta: float) -> void:
	if sprinting:
		current -= drain_rate * delta
	elif _recovery_delay_remaining > 0.0:
		_recovery_delay_remaining = maxf(_recovery_delay_remaining - delta, 0.0)
	else:
		current += regeneration_rate * delta


func can_sprint() -> bool:
	return not exhausted


func is_exhausted() -> bool:
	return exhausted


func reset() -> void:
	_recovery_delay_remaining = 0.0
	current = maximum
