extends Area3D
class_name ActionStation

@export var completed_action: bool = false
var _use: bool = false
@export var clip: Resource
@export var duration: float = -1.0

func _ready() -> void:
	if duration == -1 and clip:
		if clip is Animation:
			duration = clip.length

func set_in_use(value: bool) -> void:
	_use = value
	for child in get_children():
		if child is CollisionShape3D:
			child.disabled = not value

func get_in_use() -> bool:
	return _use

var in_use: bool:
	set(value):
		set_in_use(value)
	get:
		return get_in_use()