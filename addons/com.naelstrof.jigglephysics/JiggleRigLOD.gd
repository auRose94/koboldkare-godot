extends Node
class_name JiggleRigLOD

## Abstract base class for managing LOD of jiggle physics components.
## Adapted from Unity's JiggleRigLOD (MonoBehaviour) to Godot 4.

var jiggles: Array = []
var was_active: bool = true

func _ready() -> void:
	set_process(true)
	jiggles = []

func add_tracked_jiggle_rig(blendable) -> void:
	if jiggles.has(blendable):
		return
	jiggles.append(blendable)
	if blendable.enabled != was_active:
		blendable.enabled = was_active

func remove_tracked_jiggle_rig(blendable) -> void:
	if not jiggles.has(blendable):
		return
	jiggles.erase(blendable)

func _process(_delta: float) -> void:
	if not _check_active():
		if was_active:
			for jiggle in jiggles:
				jiggle.enabled = false
		was_active = false
		return
	if not was_active:
		for jiggle in jiggles:
			jiggle.enabled = true
	was_active = true

## Override in derived classes to define when jiggles should be active.
func _check_active() -> bool:
	return true

func _exit_tree() -> void:
	for jiggle in jiggles:
		jiggle.enabled = false