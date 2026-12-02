extends Area3D

# Converted from Unity's DeleteVolume.cs
# Original used Photon networking; simplified for single-player.
# The Area3D should have monitoring enabled and connect body_entered signal.

@export var bucket_respawn_point: Node3D

func _ready():
	# Connect the body_entered signal if not already connected in editor
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	# Check if the body is a bucket (we use a group for identification)
	if body.is_in_group("bucket"):
		# Reset bucket position to the respawn point
		body.global_position = bucket_respawn_point.global_position
		# Reset velocity if it's a RigidBody3D
		if body is RigidBody3D:
			body.linear_velocity = Vector3.ZERO
	else:
		# Destroy any other object that enters the volume
		print("Destroying object at ", body.global_position)
		body.queue_free()
