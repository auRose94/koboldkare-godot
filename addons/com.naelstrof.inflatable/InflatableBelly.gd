extends Node3D
class_name InflatableBelly

@export var target_size: float = 1.0
@export var current_size: float = 1.0

signal changed(new_value: float)

func _ready() -> void:
	pass

func set_inflation(value: float) -> void:
	current_size = value
	changed.emit(value)

func get_inflation() -> float:
	return current_size

func add_target_renderer(renderer: MeshInstance3D) -> void:
	pass