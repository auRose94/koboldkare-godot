## Ported Unity->Godot stub for OrbitCameraCharacterConfiguration.
## Stub: compiles clean; behavior TODO.

class_name OrbitCameraCharacterConfiguration
extends OrbitCameraConfiguration

func get_data(cam: Camera3D) -> OrbitCameraData:
	return OrbitCameraData.new()

func get_culling_mask() -> int:
	return 0xFFFFFFFF
