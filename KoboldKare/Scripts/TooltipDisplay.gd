extends Node
class_name TooltipDisplay

@export var tooltip_text: String = ""
@export var display_duration: float = 2.0

func show_tooltip(text: String = "") -> void:
	pass

func hide_tooltip() -> void:
	pass
