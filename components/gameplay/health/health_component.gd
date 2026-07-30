class_name HealthComponent
extends Node

signal died
signal changed(current: float, maximum: float)

@export var maximum := 100.0

var current := 100.0:
	set(value):
		var next := clampf(value, 0.0, maximum)
		if is_equal_approx(current, next):
			return
		current = next
		changed.emit(current, maximum)
		if current > 0.0:
			_dead = false
		elif not _dead:
			_dead = true
			died.emit()

var _dead := false


func damage(amount: float) -> void:
	current -= maxf(amount, 0.0)


func heal(amount: float) -> void:
	current += maxf(amount, 0.0)


func reset() -> void:
	current = maximum
