class_name FootIK
extends Node3D
## Simplified Foot IK for Godot 4
## Replaces Unity's Animator IK with direct bone manipulation.

@export var ground_mask: int = 1  # Collision layer for ground
@export var foot_offset: float = 0.05

@onready var skeleton: Skeleton3D = $Skeleton3D

var left_foot_bone: int = -1
var right_foot_bone: int = -1
var left_knee_bone: int = -1
var right_knee_bone: int = -1
var hips_bone: int = -1

func _ready():
	if skeleton == null:
		push_error("FootIK: Skeleton3D node not found as child.")
		return
	
	# Find bone indices by name (adjust names if needed)
	left_foot_bone = skeleton.find_bone("LeftFoot")
	right_foot_bone = skeleton.find_bone("RightFoot")
	left_knee_bone = skeleton.find_bone("LeftLowerLeg")
	right_knee_bone = skeleton.find_bone("RightLowerLeg")
	hips_bone = skeleton.find_bone("Hips")
	
	if left_foot_bone == -1 or right_foot_bone == -1 or left_knee_bone == -1 or right_knee_bone == -1 or hips_bone == -1:
		push_warning("FootIK: Some bones not found. Check skeleton bone names.")

func _process(_delta: float):
	if skeleton == null or left_foot_bone == -1:
		return
	_set_foot_target(left_foot_bone, left_knee_bone, hips_bone)
	_set_foot_target(right_foot_bone, right_knee_bone, hips_bone)

func _set_foot_target(foot_bone: int, knee_bone: int, hip_bone: int) -> void:
	var foot_pose: Transform3D = skeleton.get_bone_global_pose(foot_bone)
	var hip_pose: Transform3D = skeleton.get_bone_global_pose(hip_bone)
	var knee_pose: Transform3D = skeleton.get_bone_global_pose(knee_bone)
	
	var foot_pos: Vector3 = foot_pose.origin
	var hip_pos: Vector3 = hip_pose.origin
	var knee_pos: Vector3 = knee_pose.origin
	
	# Raycast downward from foot position projected up
	var local_foot: Vector3 = hip_pos - foot_pos
	var ray_origin: Vector3 = foot_pos + Vector3(local_foot.x, 0, local_foot.z)
	var ray_dist: float = local_foot.y
	
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + Vector3.DOWN * ray_dist, ground_mask)
	query.exclude = [self]
	var result: Dictionary = space_state.intersect_ray(query)
	
	if result.is_empty():
		# No ground hit, do nothing (keep animation)
		return
	
	var hit_point: Vector3 = result.position
	var hit_normal: Vector3 = result.normal
	var scale_factor: float = global_transform.basis.get_scale().x
	var target_pos: Vector3 = hit_point + hit_normal * foot_offset * scale_factor
	
	# Compute knee hint (simplified)
	var hip_to_foot: Vector3 = (foot_pos - hip_pos).normalized()
	var knee_to_hip_to_foot: Vector3 = (knee_pos - hip_pos).project(hip_to_foot) + hip_pos
	var knee_forward: Vector3 = knee_pos - knee_to_hip_to_foot
	var knee_guess: Vector3 = hip_pos + knee_forward * 3.0
	
	# Set foot bone position and rotation
	var target_pose: Transform3D = foot_pose
	target_pose.origin = target_pos
	# Align foot's up vector with hit normal, and forward with knee_forward
	var up: Vector3 = hit_normal
	var forward: Vector3 = knee_forward.normalized()
	if forward.length() < 0.001:
		forward = -hip_to_foot
	var basis: Basis = Basis.looking_at(forward, up)
	target_pose.basis = basis
	skeleton.set_bone_global_pose(foot_bone, target_pose)
	
	# Optionally adjust knee position (hint)
	var knee_target_pose: Transform3D = knee_pose
	knee_target_pose.origin = knee_guess
	skeleton.set_bone_global_pose(knee_bone, knee_target_pose)
