extends Node3D

@export var rotate_amount: float = 0.0
@export var rotate_steps: float = 0.0
@export var rotate: bool = true

func _ready():
	_rotation_loop()

func _rotation_loop():
	while rotate:
		await get_tree().create_timer(rotate_steps).timeout
		# Replicate Unity's transform.Rotate(0,0, transform.rotation.z + rotateAmount)
		# In Godot, rotation_degrees.z is the Euler angle in degrees.
		rotation_degrees.z += rotation_degrees.z + rotate_amount
