## Ported Unity->Godot stub for RagdollConfiguration.
## Stub: compiles clean; behavior TODO.

class_name RagdollConfiguration
extends Resource

@export var root_bone_path: NodePath
@export var left_arm_path: NodePath
@export var right_arm_path: NodePath

func apply_to(character: Node3D) -> void:
	pass
