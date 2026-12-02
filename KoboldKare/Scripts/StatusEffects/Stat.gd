extends Resource
class_name Stat

@export var localized_name: StringName = &""
@export var sprite: Texture2D

func get_localized_name() -> StringName:
	return localized_name
