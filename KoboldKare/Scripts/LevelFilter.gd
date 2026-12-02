extends Node

# Ported from Unity's LevelFilter.cs
# Toggles visibility of objects based on the current scene name.

@export var active_level: String
@export var enabled_objects_on_level: Array[NodePath]
@export var enabled_objects_off_level: Array[NodePath]

func _ready():
	_update_visibility()

func _update_visibility():
	var current_scene_name = get_tree().current_scene.name
	for path in enabled_objects_on_level:
		var node = get_node_or_null(path)
		if node:
			node.set("visible", current_scene_name == active_level)
	for path in enabled_objects_off_level:
		var node = get_node_or_null(path)
		if node:
			node.set("visible", current_scene_name != active_level)
