## Ported Unity->Godot stub for RagdollColliders.
## Stub: compiles clean; behavior TODO.

class_name RagdollColliders
extends RefCounted

var colliders: Array[CollisionShape3D] = []

func generate(character: Node3D) -> void:
	pass