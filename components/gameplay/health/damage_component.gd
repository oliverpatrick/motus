class_name DamageComponent
extends Node

@export var area: Area3D
@export_range(0.0, 1000.0, 0.1) var damage := 5.0
@export_range(0.05, 60.0, 0.05) var interval := 1.0

var _targets: Array[HealthComponent]
var _timer := Timer.new()


func _ready() -> void:
	add_child(_timer)
	_timer.wait_time = interval
	_timer.timeout.connect(_damage_targets)
	area.body_entered.connect(_add_target)
	area.body_exited.connect(_remove_target)


func _add_target(body: Node3D) -> void:
	if body is PlayerController and body.is_multiplayer_authority() and body.health not in _targets:
		_targets.append(body.health)
		if _timer.is_stopped():
			_timer.start()


func _remove_target(body: Node3D) -> void:
	if body is PlayerController:
		_targets.erase(body.health)
		if _targets.is_empty():
			_timer.stop()


func _damage_targets() -> void:
	for target in _targets:
		if is_instance_valid(target):
			target.damage(damage)
