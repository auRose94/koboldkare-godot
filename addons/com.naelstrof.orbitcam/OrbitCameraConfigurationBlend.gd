## Ported Unity->Godot stub for OrbitCameraConfigurationBlend.
## Stub: compiles clean; behavior TODO.

class_name OrbitCameraConfigurationBlend
extends OrbitCameraConfiguration

@export var a: Resource
@export var b: Resource
@export var blend: float = 0.5

func get_data(cam: Camera3D) -> OrbitCameraData:
	return OrbitCameraData.new()

func get_culling_mask() -> int:
	return 0xFFFFFFFF