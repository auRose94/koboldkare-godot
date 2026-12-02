class_name GameEventResponseParticleSystemPlay
extends GameEventResponse

@export var targets: Array[GPUParticles3D] = []

func invoke(owner: Node) -> void:
	super.invoke(owner)
	for target in targets:
		if target:
			target.restart()
