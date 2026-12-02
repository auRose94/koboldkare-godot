extends Node
class_name PlayerKoboldLoader

@export var kobold_scene: PackedScene

func _ready() -> void:
	pass

func spawn_player() -> Node:
	if kobold_scene == null:
		return null
	var kobold = kobold_scene.instantiate()
	add_child(kobold)
	return kobold
