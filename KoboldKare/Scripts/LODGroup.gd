extends Node
class_name LODGroup

var lod_level: int = 0

func set_lod_level(level: int) -> void:
	lod_level = level

func get_lod_level() -> int:
	return lod_level
