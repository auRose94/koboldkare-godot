class_name InflatableTransform
extends Node

@export var target_transform: Node3D

var start_scale: Vector3

func _ready() -> void:
    if target_transform:
        start_scale = target_transform.scale

func set_target(new_target_transform: Node3D) -> void:
    target_transform = new_target_transform
    if target_transform:
        start_scale = target_transform.scale

func on_size_changed(new_size: float) -> void:
    if target_transform:
        target_transform.scale = start_scale * max(new_size, 0.05)