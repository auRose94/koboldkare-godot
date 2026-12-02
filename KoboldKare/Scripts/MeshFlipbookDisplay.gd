extends MeshInstance3D

@export var meshes: Array[Mesh] = []
@export var fps: float = 10.0

func _ready():
	# Ensure we have a valid mesh instance
	if meshes.is_empty():
		push_warning("MeshFlipbookDisplay: No meshes assigned.")

func _process(delta):
	if meshes.is_empty() or fps <= 0.0:
		return
	var frame = int(round(Time.get_ticks_msec() / 1000.0 * fps)) % meshes.size()
	mesh = meshes[frame]
