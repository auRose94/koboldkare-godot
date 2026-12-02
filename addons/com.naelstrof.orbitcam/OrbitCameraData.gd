## Ported Unity->Godot stub for OrbitCameraData.
## Stub: compiles clean; behavior TODO.

class_name OrbitCameraData
extends RefCounted

var screen_point: Vector2 = Vector2(0.5, 0.5)
var position: Vector3 = Vector3.ZERO
var rotation: Quaternion = Quaternion.IDENTITY
var distance: float = 1.0
var clamp_pitch: bool = true
var clamp_yaw: bool = true
var fov: float = 65.0

func _init() -> void:
	pass

static func lerp_data(a: OrbitCameraData, b: OrbitCameraData, t: float) -> OrbitCameraData:
	var result := OrbitCameraData.new()
	result.screen_point = a.screen_point.lerp(b.screen_point, t)
	result.position = a.position.lerp(b.position, t)
	result.rotation = a.rotation.slerp(b.rotation, t)
	result.distance = lerpf(a.distance, b.distance, t)
	result.fov = lerpf(a.fov, b.fov, t)
	return result
