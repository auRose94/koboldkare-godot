class_name InflatableDick
extends Node3D

@export var target_transform: Node3D
@export var target_jiggle_root: Node3D
@export var target_penetrator: Node3D

var start_scale: Vector3
var start_jiggle_scale: Vector3
var dick_thickness_ratio: float = 0.5

func _ready() -> void:
	if target_transform:
		start_scale = target_transform.scale
	if target_jiggle_root:
		start_jiggle_scale = target_jiggle_root.scale

func set_dick_thickness(dick_thickness: float) -> void:
	dick_thickness_ratio = dick_thickness

func set_target_transform(new_target_transform: Node3D) -> void:
	target_transform = new_target_transform

func on_size_changed(new_size: float) -> void:
	if not target_transform or not target_penetrator:
		return
	var world_forward: Vector3 = target_penetrator.global_transform.basis.z
	var root_bone: Node3D = target_penetrator.get_root_bone()
	if not root_bone:
		return
	var local_forward: Vector3 = root_bone.global_transform.basis.inverse() * world_forward
	var local_others: Vector3 = Vector3.ONE - local_forward
	var squished_start_scale: Vector3 = start_scale + \
		(-local_forward * 0.5).lerp(local_forward * 0.5, dick_thickness_ratio) + \
		(local_others * 0.25).lerp(-local_others * 0.25, dick_thickness_ratio)
	target_transform.scale = squished_start_scale * max(new_size, 0.05)
	if target_jiggle_root:
		target_jiggle_root.scale = start_jiggle_scale * max(new_size, 1.0)
	target_penetrator.set_penetration_margin_of_error(min(0.1 + 1.0 / new_size, 1.0))
