class_name PunchComponent
extends Node

@export var animation: PlayerAnimationComponent
@export var health: HealthComponent
@export var left_fist: Area3D
@export var right_fist: Area3D
@export_range(0.0, 1000.0, 0.1) var damage := 10.0
@export_range(0.0, 2.0, 0.01) var strike_delay := 0.075
@export_range(0.01, 2.0, 0.01) var active_window := 0.325

var _active_fist: Area3D
var _hit_targets: Array[HitboxComponent]


func _ready() -> void:
	left_fist.monitoring = false
	right_fist.monitoring = false
	left_fist.area_entered.connect(_hit)
	right_fist.area_entered.connect(_hit)
	animation.punch_started.connect(_start_punch)


func _start_punch(index: int) -> void:
	if not is_multiplayer_authority():
		return
	_active_fist = left_fist if index == 0 else right_fist
	_hit_targets.clear()
	await get_tree().create_timer(strike_delay).timeout
	_active_fist.monitoring = true
	await get_tree().create_timer(active_window).timeout
	_active_fist.monitoring = false


func _hit(area: Area3D) -> void:
	if area is HitboxComponent and area.health != health and area not in _hit_targets:
		_hit_targets.append(area)
		area.apply_damage(damage, true)
