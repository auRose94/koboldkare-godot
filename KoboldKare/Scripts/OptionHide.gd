# OptionHide.gd
extends Node

@export var setting: SettingInt # Placeholder for custom setting class/autoload resource

@export var game_objects_to_hide: Array[Node] = []


func _ready():
    setting.changed.connect(_on_change)
    _on_change(setting.value)


# This function is called when the setting value changes
func _on_change(new_value: int) -> void:
    for obj in game_objects_to_hide:
        obj.visible = new_value == 0

# Cleanup when the node is removed from the tree
func _exit_tree():
    setting.changed.disconnect(_on_change)