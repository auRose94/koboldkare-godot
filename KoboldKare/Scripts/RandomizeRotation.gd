extends Node3D

func _ready():
    # Multiply local basis by a quaternion derived from random angle around current up vector
    rotation *= Basis().rotated(Vector3.UP, deg_to_rad(randf() * 360))