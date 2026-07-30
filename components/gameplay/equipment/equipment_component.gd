class_name EquipmentComponent
extends Node

@export var slots: Array[WeaponDefinition]
var selected_slot := 0


func select(index: int) -> void:
	if not slots.is_empty():
		selected_slot = clampi(index, 0, slots.size() - 1)


func selected_weapon() -> WeaponDefinition:
	return slots[selected_slot] if not slots.is_empty() else null
