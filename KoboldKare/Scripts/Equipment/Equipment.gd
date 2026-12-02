extends Resource
class_name Equipment

# Enums
enum EquipmentSlot {
	Misc = -1,
	Crotch = 0,
	Neck,
	Head,
	Nipples,
	Tail,
	Feet,
	Butt,
	Hands,
	Chest,
}

enum AttachPoint {
	Misc = -1,
	Crotch = 0,
	Neck,
	Head,
	Chest,
	LeftNipple,
	RightNipple,
	TailBase,
	LeftCalf,
	RightCalf,
	LeftHand,
	RightHand,
	LeftForearm,
	RightForearm,
	LeftArm,
	LeftLeg,
	LeftFeet,
	RightArm,
	RightLeg,
	RightFeet,
}

# Inner class for attach point references
class AttachPointReference:
	var attach_point: AttachPoint
	var target_transform: Node3D

# Exported variables
@export var sprite: Texture2D
@export var hide_in_first_person_when_worn: bool = false
@export var can_manually_unequip: bool = true
@export var slot: EquipmentSlot
@export var ground_prefab: PackedScene
@export var localized_name: String
@export var localized_description: String

# Called when the equipment is equipped
func on_equip(k: Kobold, ground_prefab: PackedScene) -> Array:
	# If we take up a slot, and we're actually being picked up off the ground,
	# then we should unequip all the same slot.
	if slot != EquipmentSlot.Misc and ground_prefab != null:
		var inventory = k.get_inventory()
		while inventory.get_equipment_in_slot(slot) != null:
			inventory.remove_equipment(slot, true)
	return []

# Called when the equipment is unequipped
func on_unequip(kobold: Node, drop_on_ground: bool = true) -> Node3D:
	# In single-player, we can simply instantiate the ground prefab if needed.
	if drop_on_ground and ground_prefab != null:
		return ground_prefab.instantiate()
	return null

# Validation function (replaces OnValidate)
func _validate():
	if ground_prefab == null:
		push_warning("Equipment has no ground prefab assigned.")
