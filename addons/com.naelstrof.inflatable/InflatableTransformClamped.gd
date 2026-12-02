extends Node3D
class_name InflatableTransformClamped

## Clamps the scale of a target node based on an inflatable size value.
## This is a Godot port of the Unity InflatableTransformClamped class.

@export var target_transform: Node3D
@export var min_scale: float = 0.05
@export var max_scale: float = INF

var start_scale: Vector3 = Vector3.ONE


func _ready() -> void:
	if target_transform:
		start_scale = target_transform.scale
	else:
		push_error("InflatableTransformClamped: target_transform is not assigned.")


## Sets the target transform after initialization.
func set_target(new_target: Node3D) -> void:
	target_transform = new_target
	if target_transform:
		start_scale = target_transform.scale


## Called when the inflatable size changes.
func on_size_changed(new_size: float) -> void:
	if not target_transform:
		return
	var clamped_size: float = clamp(new_size, min_scale, max_scale)
	target_transform.scale = start_scale * clamped_size