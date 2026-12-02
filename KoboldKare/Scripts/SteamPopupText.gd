extends Node
class_name SteamPopupText

enum SteamPopupTextMode { ACTIVE, INACTIVE }

@export var mode: int = SteamPopupTextMode.ACTIVE
@onready var target_field: Control = get("TargetField")

func _enter_tree() -> void:
	pass

func on_select(_new_text: String) -> void:
	pass

func on_end_edit(_new_text: String) -> void:
	pass
