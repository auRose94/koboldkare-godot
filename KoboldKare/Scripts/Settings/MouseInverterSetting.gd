@tool
extends Resource
class_name MouseInverterSetting

@export var inverted: bool = false

func is_inverted() -> bool:
	return inverted

func set_inverted(value: bool) -> void:
	inverted = value
