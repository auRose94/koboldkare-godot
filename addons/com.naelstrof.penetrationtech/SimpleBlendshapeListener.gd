## Ported Unity->Godot stub for SimpleBlendshapeListener.
## Stub: compiles clean; behavior TODO.

class_name SimpleBlendshapeListener
extends Node3D

@export var target_mesh: MeshInstance3D
@export var blendshape: String = ""

func _process(delta: float) -> void:
	pass