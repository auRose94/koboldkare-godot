extends Resource
class_name OrbitCameraCharacterHitmanConfiguration

var stand_pivot: Node3D
var crouch_pivot: Node3D
var butt_pivot_center: Node3D
var butt_oogle: Node3D
var head_oogle: Node3D
var character: Node3D

func get_data(cam: Camera3D) -> OrbitCameraData:
	return OrbitCameraData.new()
