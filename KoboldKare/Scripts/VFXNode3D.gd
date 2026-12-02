extends Node3D
class_name VFXNode3D

@export var is_playing: bool = false

func play() -> void:
	is_playing = true

func stop() -> void:
	is_playing = false
