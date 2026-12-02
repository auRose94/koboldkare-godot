extends Resource
class_name MeshFlipbookData

@export var meshes: Array[Mesh] = []
@export var fps: float = 10.0

func get_mesh_at_time(time: float) -> Mesh:
	if meshes.is_empty():
		return null
	var index = int(time * fps) % meshes.size()
	return meshes[index]
