extends OrbitCameraBasicConfiguration
class_name OrbitCameraConfigurationSlide

var pivot_a: Node3D
var pivot_b: Node3D

func get_data(cam: Camera3D) -> OrbitCameraData:
	return OrbitCameraData.new()

func set_other_pivot(new_pivot: OrbitCameraPivotBase) -> void:
	pivot_b = new_pivot
