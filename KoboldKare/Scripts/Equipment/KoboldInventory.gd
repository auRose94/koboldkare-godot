extends Node3D
class_name KoboldInventory

signal equipment_changed

@export var max_slots: int = 4

var equipped: Array = []

func pickup_equipment(equipment_id: int, slot: int = -1) -> void:
	pass

func equip(equipment: Resource) -> void:
	equipped.append(equipment)
	equipment_changed.emit()

func unequip(equipment: Resource) -> void:
	equipped.erase(equipment)
	equipment_changed.emit()

func get_all_equipment() -> Array:
	return equipped

func get_equipment_slot(equipment: Resource) -> int:
	return 0

func is_equipped(equipment: Resource) -> bool:
	return equipped.has(equipment)