class_name WeaponDefinition
extends Resource

@export_enum("Unarmed", "Melee", "Handgun", "Submachine Gun", "Assault Rifle", "Shotgun", "Special", "Throwable") var category := 0
@export var display_name: String
@export var equipped_scene: PackedScene
