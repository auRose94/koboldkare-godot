extends Node3D

@export var forward: Vector3 = Vector3(0, 0, 1)  # Unity's Vector3.forward
@export var world_up: Vector3 = Vector3.UP
@export var main: Camera3D

func _ready():
	if main == null:
		main = get_viewport().get_camera_3d()

func _process(_delta):
	if main == null:
		main = get_viewport().get_camera_3d()
		return

	var dir = (main.global_position - global_position).normalized()
	if dir.length_squared() < 0.0001:
		return

	# Rotate so that the object's forward vector points toward the camera
	var forward_global = global_transform.basis * forward
	var q1 = Quaternion(forward_global, dir)
	global_rotation = q1 * global_rotation

	# Align the object's up vector with the world up
	var up_global = global_transform.basis.y
	var q2 = Quaternion(up_global, world_up)
	global_rotation = q2 * global_rotation
