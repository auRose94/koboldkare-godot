extends Node3D
class_name MultiSelectToggle

@export var label: String = ""
@export var selected: bool = false

func set_selected(v: bool) -> void:
	selected = v

func is_selected() -> bool:
	return selected
