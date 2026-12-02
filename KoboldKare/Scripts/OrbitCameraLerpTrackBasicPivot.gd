extends Node3D
class_name OrbitCameraLerpTrackBasicPivot

@export var screen_offset: Vector2 = Vector2(0.5, 0.0)
@export var desired_distance_from_pivot: float = 1.0

var data: OrbitCameraData = OrbitCameraData.new()

func set_info(p_screen_offset: Vector2, p_desired_distance: float) -> void:
	screen_offset = p_screen_offset
	desired_distance_from_pivot = p_desired_distance

func get_camera_data(camera: Camera3D) -> OrbitCameraData:
	return OrbitCameraData.new()

func is_distance_from_pivot(camera: Camera3D, camera_data: OrbitCameraData) -> bool:
	return false

func get_data(camera: Camera3D) -> OrbitCameraData:
	var result := OrbitCameraData.new()
	result.screen_point = screen_offset
	result.distance = desired_distance_from_pivot
	return result
