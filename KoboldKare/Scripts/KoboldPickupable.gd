extends Node3D
# KoboldPickupable.gd
# Ported from Unity C# script KoboldPickupable.cs
# Network layer (Photon) omitted for single-player Godot.

@export var kobold_animator: AnimationTree

var carried: float = 0.0
var picked_up: float = 0.0
var trans_speed: float = 1.0

func _process(delta: float) -> void:
	carried = move_toward(carried, picked_up, delta * trans_speed)
	if kobold_animator:
		kobold_animator.set("parameters/Carried", carried)

func on_grab() -> void:
	picked_up = 1.0
	trans_speed = 5.0

func on_release() -> void:
	picked_up = 0.0
	trans_speed = 1.0
