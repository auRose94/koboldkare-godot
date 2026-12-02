extends Node3D
## PhotonTransformView placeholder for single-player Godot.
## This script replaces the Unity PhotonTransformView editor component.
## Since network is omitted, it only exposes the synchronization options
## as exported properties for inspector configuration.

@export var synchronize_position : bool = true
@export var synchronize_rotation : bool = true
@export var synchronize_scale : bool = true
@export var use_local : bool = false

func _ready() -> void:
	# No network synchronization in single-player mode.
	pass