extends Node
class_name TextRTLFixer

@export var text: Label

func _ready() -> void:
	if text == null and has_node("Text"):
		text = get_node("Text") as Label

func text_updated(new_string: String) -> void:
	pass

func is_text_rtl(new_string: String) -> bool:
	return false

func fixed_text_rtl(new_string: String) -> String:
	return new_string

func has_text() -> bool:
	return text != null
