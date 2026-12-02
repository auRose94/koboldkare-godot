extends Node3D
# AudioListenerAutoPlacement - Ported from Unity to Godot 4
# This script makes the attached node follow the active camera's position and rotation.

func _process(_delta: float) -> void:
	var cam = get_viewport().get_camera_3d()
	if cam == null:
		return
	global_position = cam.global_position
	global_rotation = cam.global_rotation