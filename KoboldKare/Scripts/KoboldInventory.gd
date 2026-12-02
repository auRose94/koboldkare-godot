extends Node

signal equipment_changed(new_equipment)

var equipment: Array = []
var equipment_displays: Dictionary = {}
var kobold: Node

func _ready():
	kobold = get_parent()

func get_all_equipment() -> Array:
	return equipment.duplicate()

func get_equipment_instance_count(thing) -> int:
	var count = 0
	for e in equipment:
		if e == thing:
			count += 1
	return count

func get_equipment_in_slot(slot):
	for e in equipment:
		if e.slot == slot:
			return e
	return null

func pickup_equipment(thing, ground_prefab = null) -> void:
	var displays = thing.on_equip(kobold, ground_prefab)
	if not equipment_displays.has(thing):
		equipment_displays[thing] = []
	equipment_displays[thing].append(displays)
	equipment.append(thing)
	equipment_changed.emit(equipment)

func contains(thing) -> bool:
	return equipment.has(thing)

func remove_equipment_from_slot(slot, drop_on_ground: bool) -> void:
	var e = get_equipment_in_slot(slot)
	if e != null:
		remove_equipment(e, drop_on_ground)

func remove_equipment(thing, drop_on_ground: bool) -> void:
	if not equipment.has(thing):
		return
	equipment.erase(thing)
	thing.on_unequip(kobold, drop_on_ground)
	var displays = equipment_displays[thing][0]
	for obj in displays:
		obj.queue_free()
	equipment_displays[thing].erase(0)
	equipment_changed.emit(equipment)

func replace_equipment_with(new_equipment: Array) -> void:
	var same = new_equipment.size() == equipment.size()
	if same:
		for i in range(equipment.size()):
			if equipment[i] != new_equipment[i]:
				same = false
				break
	if same:
		return
	while equipment.size() > 0:
		remove_equipment(equipment[0], false)
	for e in new_equipment:
		pickup_equipment(e, null)

func get_count() -> int:
	return equipment.size()
