extends RefCounted

# Enum for equipment change source
enum EquipmentChangeSource { MISC, DROP, PICKUP, NETWORK }

# Inner class to hold equipment and its associated game objects
class EquipmentGameObjectsPair:
    var equipment
    var game_objects: Array = []

    func _init(e, objects):
        equipment = e
        game_objects = objects

# Signal emitted when equipment changes
signal equipment_changed(inventory, source)

# Reference to the owning Kobold
var kobold

# List of EquipmentGameObjectsPair
var equipment: Array = []

func _init(k):
    kobold = k

# Add equipment, optionally with a ground prefab
func add_equipment(e, source, ground_prefab = null):
    # If slot is not Misc, remove any existing equipment in the same slot
    if e.slot != "Misc":  # Assuming Equipment.EquipmentSlot.MISC is a string; adjust if enum
        for pair in equipment:
            if pair.equipment.slot == e.slot:
                remove_equipment_by_equipment(pair.equipment, EquipmentChangeSource.DROP)

    var objects = e.on_equip(kobold, ground_prefab)
    equipment.append(EquipmentGameObjectsPair.new(e, objects))
    equipment_changed.emit(self, source)

# Remove equipment by index
func remove_equipment_by_id(id: int, source, drop_on_ground: bool = true):
    if id < 0 or id >= equipment.size():
        return
    var pair = equipment[id]
    var e = pair.equipment
    e.on_unequip(kobold, drop_on_ground)
    if pair.game_objects != null:
        for g in pair.game_objects:
            g.queue_free()
    equipment.remove_at(id)
    equipment_changed.emit(self, source)

# Clear all equipment
func clear(source, drop_on_ground: bool = true):
    while equipment.size() > 0:
        remove_equipment_by_equipment(equipment[0].equipment, source, drop_on_ground)
    equipment_changed.emit(self, source)

# Remove equipment by Equipment instance
func remove_equipment_by_equipment(e, source, drop_on_ground: bool = true, remove_all_instances: bool = false):
    var i = 0
    while i < equipment.size():
        if equipment[i].equipment == e:
            e.on_unequip(kobold, drop_on_ground)
            if equipment[i].game_objects != null:
                for g in equipment[i].game_objects:
                    g.queue_free()
            equipment.remove_at(i)
            if not remove_all_instances:
                equipment_changed.emit(self, source)
                return
        else:
            i += 1
    equipment_changed.emit(self, source)

# Remove equipment by EquipmentGameObjectsPair
func remove_equipment_by_pair(pair, source, drop_on_ground: bool = true):
    pair.equipment.on_unequip(kobold, drop_on_ground)
    if pair.game_objects != null:
        for g in pair.game_objects:
            g.queue_free()
    equipment.erase(pair)
    equipment_changed.emit(self, source)
