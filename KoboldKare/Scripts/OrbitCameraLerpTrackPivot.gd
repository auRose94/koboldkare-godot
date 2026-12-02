extends Node3D
# OrbitCameraLerpTrackPivot - Godot 4 port of Unity C# script.
# This script makes a camera pivot smoothly track a target bone/node using a lerp.

class_name OrbitCameraLerpTrackPivot

# Reference to the target node (bone) to track
var target_transform: Node3D = null
# Reference to the ragdoller (if needed)
var ragdoller: Node = null
# Reference to the character controller animator (if needed)
var character_controller_animator: Node = null
# FOV value (can be set externally or from a settings system)
var fov: float = 70.0
# Speed of the lerp tracking
var lerp_track_speed: float = 0.1
# Last known position (used when inactive)
var last_position: Vector3 = Vector3.ZERO

# Initialize the pivot with a target node, optional parent node, and lerp speed.
# In Unity this took an Animator and a HumanBodyBones enum; here we accept a Node3D.
func initialize(target_node: Node3D, parent_node: Node3D = null, track_speed: float = 0.1) -> void:
	target_transform = target_node
	lerp_track_speed = track_speed
	
	# Reparent this node to the given parent (e.g., the hips bone)
	if parent_node:
		reparent(parent_node)
	
	# Get references to related components (optional)
	ragdoller = get_parent().get_node_or_null("Ragdoller") if get_parent() else null
	character_controller_animator = get_parent().get_node_or_null("CharacterControllerAnimator") if get_parent() else null
	
	# Set initial position to the target's position (in local space)
	if target_transform:
		global_position = target_transform.global_position
		last_position = global_position

# Get the pivot position, respecting whether the node is active.
func get_pivot_position(cam_rotation: Quaternion) -> Vector3:
	if not is_inside_tree():
		return last_position
	last_position = global_position
	return last_position

# Called every frame; lerp the pivot towards the target.
func _process(delta: float) -> void:
	if not target_transform:
		return
	
	# Compute local positions relative to parent
	var local_a: Vector3 = position
	var local_b: Vector3 = get_parent().to_local(target_transform.global_position)
	var correction: Vector3 = local_b - local_a
	var diff: float = correction.length()
	
	# Move towards the target using a speed that scales with distance
	var step: float = (0.1 + diff) * delta * lerp_track_speed
	position = local_a.move_toward(local_b, step)

# Instantly snap to the target position (local space).
func snap_instant() -> void:
	if target_transform and get_parent():
		position = get_parent().to_local(target_transform.global_position)

# Return camera data as a dictionary (equivalent to OrbitCameraData struct).
func get_data(camera: Camera3D) -> Dictionary:
	var rot: Quaternion = camera.global_transform.basis.get_rotation_quaternion()
	return {
		"fov": fov,
		"clamp_pitch": true,
		"clamp_yaw": false,
		"distance": 0.0,
		"screen_point": Vector2.ONE * 0.5,
		"rotation": rot,
		"position": get_pivot_position(rot)
	}