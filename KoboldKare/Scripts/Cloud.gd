extends Node3D
class_name Cloud

signal reset_trigger(cloud: Cloud)

var bounds_center: Vector3
var bounds_extents: Vector3
var speed: float

func set_bounds(bounds: AABB) -> void:
	bounds_center = bounds.position + bounds.size / 2.0
	bounds_extents = bounds.size / 2.0

func set_bounds_v2(center: Vector3, extents: Vector3) -> void:
	bounds_center = center
	bounds_extents = extents

func _ready() -> void:
	scale = Vector3.ONE * randf_range(25.0, 40.0)
	quaternion = Quaternion.from_euler(Vector3(randf_range(0, 360), randf_range(0, 360), randf_range(0, 360)))
	reset()

func reset() -> void:
	speed = randf_range(2.0, 8.0)
	position = Vector3(
		bounds_center.x + bounds_extents.x,
		randf_range(bounds_center.y - bounds_extents.y, bounds_center.y + bounds_extents.y),
		randf_range(bounds_center.z - bounds_extents.z, bounds_center.z + bounds_extents.z)
	)

func _process(delta: float) -> void:
	position -= Vector3.RIGHT * (delta * speed)
	rotate(Vector3(0, 0, 1), -delta * speed)
	if position.x < bounds_center.x - bounds_extents.x:
		reset()
		reset_trigger.emit(self)
