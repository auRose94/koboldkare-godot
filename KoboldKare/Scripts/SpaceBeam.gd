extends Node3D
class_name SpaceBeam

@export var target_camera: Camera3D
@export_range(0.0, 1.0) var scale_factor: float = 0.1
@export var visibility_param: String = ""

func _physics_process(delta: float) -> void:
	pass

func _process(delta: float) -> void:
	pass
