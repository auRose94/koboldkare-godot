## Ported Unity->Godot stub for OrbitCameraBasicConfiguration.
## Stub: compiles clean; behavior TODO.

class_name OrbitCameraBasicConfiguration
extends Resource

func get_data(cam: Camera3D) -> OrbitCameraData:
	return OrbitCameraData.new()

func get_culling_mask() -> int:
	return 0xFFFFFFFF
