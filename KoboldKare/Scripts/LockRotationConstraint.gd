extends Node3D

# The local direction that should be aligned to world up.
# In Unity, Vector3.forward is (0,0,1). We keep the same vector.
var up_dir := Vector3(0, 0, 1)

func _process(delta):
	# Get the world-space direction of the local up_dir axis.
	var current_world_dir = global_transform.basis * up_dir
	# Compute a quaternion that rotates current_world_dir to world up.
	var q = Quaternion(current_world_dir.normalized(), Vector3.UP)
	# Apply the rotation to the current basis.
	global_transform.basis = q * global_transform.basis
