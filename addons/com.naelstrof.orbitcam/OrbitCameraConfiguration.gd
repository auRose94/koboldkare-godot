class_name OrbitCameraConfiguration
extends Resource

## Base class for orbit camera configurations.
## Subclasses must override get_data() to return an OrbitCameraData.

func get_data(camera: Camera3D) -> OrbitCameraData:
	# Abstract method - should be overridden by subclasses.
	assert(false, "get_data() must be overridden")
	return null

func get_culling_mask() -> int:
	return ~0