extends OrbitCameraLerpTrackPivot
class_name OrbitRagdollPivot

var frozen: bool = false
var freezed_position: Vector3 = Vector3.ZERO

func _physics_process(delta: float) -> void:
	pass

func set_frozen(new_frozen: bool) -> void:
	frozen = new_frozen
	freezed_position = global_position

func get_ragdoll_camera_data(camera: Camera3D) -> OrbitCameraData:
	var result := OrbitCameraData.new()
	result.position = freezed_position if frozen else global_position
	return result
