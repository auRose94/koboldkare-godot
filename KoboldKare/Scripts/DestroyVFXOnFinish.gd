extends Node3D

var particles: GPUParticles3D = null
var initialized: bool = false

func _ready() -> void:
	particles = _find_particles(self)

func _find_particles(node: Node) -> GPUParticles3D:
	for child in node.get_children():
		if child is GPUParticles3D:
			return child
		var found = _find_particles(child)
		if found:
			return found
	return null

func _physics_process(delta: float) -> void:
	if not initialized:
		initialized = true
		return
	if particles and particles.particle_count == 0:
		queue_free()
