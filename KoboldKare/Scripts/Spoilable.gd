extends RefCounted
class_name Spoilable

@export var is_spoiled: bool = false
@export var spoil_time: float = 60.0

func spoil() -> void:
	is_spoiled = true

func is_spoiled_state() -> bool:
	return is_spoiled
