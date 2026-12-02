extends RefCounted
class_name Selectable

var is_selected: bool = false

func select() -> void:
	is_selected = true

func deselect() -> void:
	is_selected = false
