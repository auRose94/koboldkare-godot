extends Resource
class_name OrbitCameraCharacterBaseConfiguration

var stand_pivot: Node3D
var crouch_pivot: Node3D
var butt_pivot: Node3D
var dick_pivot: Node3D

func set_pivots(shoulder: Node3D, butt: Node3D, dick: Node3D) -> void:
	stand_pivot = shoulder
	butt_pivot = butt
	dick_pivot = dick

func get_data(cam: Camera3D) -> OrbitCameraData:
	return OrbitCameraData.new()
