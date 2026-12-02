extends Resource
class_name WearableEquipment

# Enum for attach points (mirrors Unity's Equipment.AttachPoint)
enum AttachPoint {
	CUSTOM,
	HEAD,
	TORSO,
	ARMS,
	LEGS,
	TAIL,
	GENITALS,
	BREASTS,
	HANDS,
	FEET,
	BACK,
	MOUTH,
	EYES,
	HORNS,
	WINGS
}

# Nested class for prefab-attach point pair
class PrefabAttachPointPair:
	var wearable_prefab: PackedScene
	var attach_point: AttachPoint
	var stacks: bool = false
	var stack_offset: Vector3 = Vector3.ZERO

	func _init(p_prefab: PackedScene = null, p_attach_point: AttachPoint = AttachPoint.CUSTOM, p_stacks: bool = false, p_offset: Vector3 = Vector3.ZERO):
		wearable_prefab = p_prefab
		attach_point = p_attach_point
		stacks = p_stacks
		stack_offset = p_offset

# List of wearable prefab pairs
@export var wearables: Array = []

# Base Equipment class (simplified)
# In a full port, this would be a separate script
class EquipBase:
	func on_equip(kobold: Node3D, ground_prefab: PackedScene) -> Array[Node3D]:
		return []
	func on_unequip(kobold: Node3D, drop_on_ground: bool = true) -> Node3D:
		return null

# Override on_equip
func on_equip(kobold: Node3D, ground_prefab: PackedScene) -> Array[Node3D]:
	# Call base (if needed)
	var base_result: Array = []
	var inventory = kobold.get_node("KoboldInventory") as Node
	if inventory == null:
		push_error("KoboldInventory not found on kobold")
		return []

	var stuff: Array[Node3D] = []
	var i = 0
	for pair in wearables:
		var ecount = inventory.get_equipment_instance_count(self)
		if pair.stacks:
			var target_attach = kobold.get_attach_point_transform(pair.attach_point)
			var target_forward = Vector3.UP
			if target_attach.get_child_count() != 0:
				target_forward = target_attach.get_child(0).position.normalized()
			var offset = ecount * pair.stack_offset
			offset += pair.wearable_prefab.instantiate().get_child(0).position  # Get first child's local position
			if offset.dot(target_forward) > 0.0:
				target_attach = _find_bone_attach_down(target_attach, offset)
				offset -= pair.wearable_prefab.instantiate().get_child(0).position
			else:
				target_attach = _find_bone_attach_up(target_attach, offset)

			var wearable = pair.wearable_prefab.instantiate()
			target_attach.add_child(wearable)
			wearable.position += offset
			stuff.append(wearable)
		else:
			var wearable = pair.wearable_prefab.instantiate()
			var attach = kobold.get_attach_point_transform(pair.attach_point)
			attach.add_child(wearable)
			stuff.append(wearable)
	return stuff

# Helper: find bone attach up
func _find_bone_attach_up(current_bone: Node3D, remaining_offset: Vector3) -> Node3D:
	if current_bone.get_parent() == null:
		return current_bone
	var bone_length = current_bone.position.length()
	if remaining_offset.length() < bone_length:
		return current_bone.get_parent()
	remaining_offset *= (remaining_offset.length() - bone_length) / remaining_offset.length()
	return _find_bone_attach_up(current_bone.get_parent(), remaining_offset)

# Recursive: find nearest bone down
func _find_bone_attach_down(current_bone: Node3D, remaining_offset: Vector3) -> Node3D:
	if current_bone.get_child_count() <= 0:
		return current_bone
	var bone_length = current_bone.get_child(0).position.length()
	if remaining_offset.length() < bone_length:
		return current_bone
	remaining_offset *= (remaining_offset.length() - bone_length) / remaining_offset.length()
	return _find_bone_attach_down(current_bone.get_child(0), remaining_offset)

# Override on_unequip
func on_unequip(kobold: Node3D, drop_on_ground: bool = true) -> Node3D:
	# Simplified: just call base and return null
	return _on_unequip_base(kobold, drop_on_ground)

# Base implementation (simplified)
func _on_unequip_base(kobold: Node3D, drop_on_ground: bool) -> Node3D:
	# In a full port, this would handle removing the equipment and possibly dropping a ground item
	return null
