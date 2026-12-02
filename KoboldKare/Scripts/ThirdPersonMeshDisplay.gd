extends Node3D

# Global constants for material parameters used by various components.
const HEAD_MATERIAL_PARAM: String = "Head"


@export var materials_list: Array[Material]
@export var smrCopies: Dictionary[MeshInstance3D, MeshInstance3D] = {}

var kobold: Kobold
var physics: JiggleSkin
var proceduralDeformation: ProceduralDeformation
var group: LODGroup # Assuming this node/component exists and handles rendering levels.

# Used for generating reflections (mirrors). These instances are created in memory 
# to perfectly copy the skinned mesh components of the original character's visible body parts.
var dissolveTargets: Array[MeshInstance3D] = []


func regenerate_mirror() -> void:
	pass

func _enter_tree():
	for material in materials_list:
		material.set("Head", 1.0)

	regenerate_mirror()