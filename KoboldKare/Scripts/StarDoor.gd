extends Node3D
class_name StarDoor

@export var star_requirement: int = 1
@export var star_door_break_audio: AudioStream
@export var dissolve_duration: float = 2.0

var is_open: bool = false

func use() -> void:
	open_door()

func use_with_kobold(_kobold: Node) -> void:
	open_door()

func open_door() -> void:
	if is_open:
		return
	is_open = true

func _can_use(kobold: Node) -> bool:
	return not is_open
