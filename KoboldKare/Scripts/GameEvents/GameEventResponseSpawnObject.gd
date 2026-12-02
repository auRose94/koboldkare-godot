extends Node

class_name GameEventResponseSpawnObject

@export var prefab: PackedScene
@export var spawn_point: Node3D

func invoke(owner: Node) -> void:
	# Call base if needed (but we don't have base)
	# base.invoke(owner) # if there was a base class
	if prefab == null or spawn_point == null:
		return
	var instance = prefab.instantiate()
	instance.global_position = spawn_point.global_position
	instance.global_rotation = Vector3.ZERO
	# Add to the scene tree
	var scene = owner.get_tree().current_scene
	if scene:
		scene.add_child(instance)
	else:
		owner.add_child(instance)
