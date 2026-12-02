extends Node

@export var activate_on_scene_name : String = ""

func _ready() -> void:
	# Connect to the scene change signal
	get_tree().connect("scene_changed", Callable(self, "_on_scene_changed"))
	# Initial check in case we are already in the correct scene
	_update_active_state()

func _on_scene_changed() -> void:
	_update_active_state()

func _update_active_state() -> void:
	var current_scene : Node = get_tree().current_scene
	if current_scene == null:
		return

	var should_activate := current_scene.name == activate_on_scene_name

	# Enable/disable processing as a proxy for active state
	set_process(should_activate)
	set_physics_process(should_activate)