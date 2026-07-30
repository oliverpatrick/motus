extends Node

@export var map_icon: Texture
@export var icon_color: Color = Color.WHITE

@onready var icon_sprite: Sprite3D = $IconSprite

func _ready() -> void:
	if map_icon:
		icon_sprite.texture = map_icon
	else:
		icon_sprite.texture = preload("res://components/gameplay/minimap/white-dot.png")
		icon_sprite.modulate = icon_color
