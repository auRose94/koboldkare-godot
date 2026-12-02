## Ported Unity->Godot stub for OrbitCameraCutscenePivot.
## Stub: compiles clean; behavior TODO.

class_name OrbitCameraCutscenePivot
extends OrbitCameraPivotBasic

func get_position() -> Vector3:
	return global_position

func get_camera_rotation() -> Quaternion:
	return global_transform.basis.get_rotation_quaternion()
