extends Node
class_name RotateByTime

@export var axis: Vector3 = Vector3(0, 0, 1)
@export var initial_offset: float = 0.0
@export var multiplier: float = 1.0

const DEGREES_PER_SECOND: float = PI * 2.0

var accumulator: float = 0.0
var rotation_value: Vector3 = Vector3.ZERO

func _physics_process(delta: float) -> void:
	accumulator += DEGREES_PER_SECOND * multiplier * delta
	rotation_value = basis_rotate(rotation_value, axis, accumulator)

func basis_rotate(current: Vector3, p_axis: Vector3, angle: float) -> Vector3:
	var b := Basis(p_axis, angle)
	return b * current
