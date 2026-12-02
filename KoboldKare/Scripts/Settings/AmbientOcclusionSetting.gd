extends Node
# AmbientOcclusionSetting - toggles ambient occlusion in the Godot environment.
# This is a port from Unity's ScriptableObject setting, adapted for Godot 4.

signal value_changed(new_value: int)

var current_value: int = 1

func set_value(value: int) -> void:
    current_value = value
    _apply_setting(value)
    value_changed.emit(value)

func get_value() -> int:
    return current_value

func _apply_setting(value: int) -> void:
    # Find the WorldEnvironment node in the current scene
    var env = get_tree().current_scene.get_node_or_null("WorldEnvironment")
    if env == null:
        push_warning("WorldEnvironment node not found in scene")
        return
    # Toggle SSAO (Screen Space Ambient Occlusion)
    env.environment.ssao_enabled = value != 0