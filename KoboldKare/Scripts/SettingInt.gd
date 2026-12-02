extends Resource
class_name SettingInt

@export var value: int = 0
@export var default_value: int = 0

func get_value() -> int:
	return value

func set_value(v: int) -> void:
	value = v
