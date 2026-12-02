extends Node
class_name GameEventResponseSpawnObjectList

## Ported from Unity's GameEventResponseSpawnObjectList
## Spawns a prefab at each spawn point, optionally clearing them after use.

@export var prefab: PackedScene
@export var spawn_points: Array[Node3D] = []
@export var single_use: bool = false

func invoke(owner: Node) -> void:
	# Base class invoke would go here if we had one; we'll just proceed.
	for point in spawn_points:
		if point == null or prefab == null:
			continue
		var instance = prefab.instantiate()
		if instance == null:
			continue
		# Add to the same parent as the owner to keep the scene hierarchy clean
		owner.get_parent().add_child(instance)
		# Copy the full transform (position, rotation, scale)
		instance.global_transform = point.global_transform
	
	if single_use:
		spawn_points.clear()
