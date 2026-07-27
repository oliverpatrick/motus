## Autoloaded singleton providing global references to the local player, active game, and camera.
extends Node

## Emitted when the local player node changes (e.g. on spawn or despawn).
signal local_player_changed(player: Node)

@export var click_sound: AudioStreamPlayer

var connection: Control

var third_person_game: ThirdPersonGame

var local_player: Node:
	get:
		return local_player
	set(value):
		local_player = value
		local_player_changed.emit(value)
