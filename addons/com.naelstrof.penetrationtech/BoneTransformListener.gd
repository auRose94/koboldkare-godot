extends Node
## BoneTransformListener - Simple Bone Offset Correction Listener
## Based on Penetration Tech's BoneTransformListener for Unity.
## This listener adjusts a bone's local translation based on penetration offset.

class_name BoneTransformListener

## The bone (or any Node3D) to be offset-corrected.
@export var offset_correction_bone: Node3D

var original_local_position: Vector3 = Vector3.ZERO
var local_offset: Vector3 = Vector3.ZERO
var has_original_position: bool = false

## Called by the Penetrable system when this listener is enabled.
func on_enable(penetrable: Node3D) -> void:
	if offset_correction_bone == null:
		return
	original_local_position = offset_correction_bone.position
	has_original_position = true

## Called by the Penetrable system when this listener is disabled.
func on_disable() -> void:
	if has_original_position and offset_correction_bone:
		offset_correction_bone.position = original_local_position
		has_original_position = false

## Called when the penetration offset changes in world space.
func on_penetration_offset_change(world_offset: Vector3) -> void:
	if not has_original_position or offset_correction_bone == null:
		return
	var parent := offset_correction_bone.get_parent()
	if parent is Node3D:
		local_offset = parent.global_transform.basis.inverse() * world_offset
		offset_correction_bone.position = original_local_position + local_offset

## Validates the listener's configuration.
func assert_valid() -> void:
	if offset_correction_bone == null:
		push_error("Offset correction bone is null.")