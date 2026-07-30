class_name HitboxComponent
extends Area3D

@export var health: HealthComponent
@export var animation: PlayerAnimationComponent
@export var sounds: PlayerSoundsComponent
@export_enum("Hit_Chest", "Hit_Head") var reaction_animation := "Hit_Chest"
@export_range(0.0, 10.0, 0.1) var damage_multiplier := 1.0
@export_range(0.0, 1000.0, 1.0) var maximum_damage_per_hit := 200.0


func apply_damage(amount: float, play_impact := false) -> void:
	var final_damage := clampf(amount * damage_multiplier, 0.0, maximum_damage_per_hit)
	if is_multiplayer_authority():
		_receive_damage(final_damage, play_impact)
	else:
		_receive_damage.rpc_id(get_multiplayer_authority(), final_damage, play_impact)


@rpc("any_peer", "call_remote", "reliable")
func _receive_damage(amount: float, play_impact: bool) -> void:
	if health and is_multiplayer_authority():
		health.damage(clampf(amount, 0.0, maximum_damage_per_hit))
		animation.play_hit.rpc(StringName(reaction_animation))
		sounds.play_damage.rpc(play_impact)
