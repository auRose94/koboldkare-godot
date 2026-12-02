class_name PhysicsMaterialDatabase
extends Object

static var optimized_lookup: Dictionary = {}

static func add_to_lookup(group: PhysicsAudioGroup) -> void:
	for material in group.associated_materials:
		if optimized_lookup.has(material):
			if not optimized_lookup[material].has(group):
				optimized_lookup[material].append(group)
			continue
		optimized_lookup[material] = [group]

static func get_physics_audio_group(material: PhysicsMaterial) -> PhysicsAudioGroup:
	if material == null:
		return null
	if not optimized_lookup.has(material):
		return null
	var groups: Array = optimized_lookup[material]
	if groups.size() == 0:
		return null
	return groups[randi_range(0, groups.size() - 1)]