class_name AimAtJoint
extends RigidBody3D

@export var connected_body_path: NodePath
@export var local_anchor: Vector3
@export var local_connected_anchor: Vector3
@export var local_connected_aim_vector: Vector3
@export var local_transform_path: NodePath
@export var local_aim_vector: Vector3
@export var local_up_vector: Vector3
@export var world_up_vector: Vector3 = Vector3.UP
@export var spring_strength: float = 10.0
@export var softness: float = 90.0
@export var damping_strength: float = 1.0
@export_range(0.0, 1.0) var weight: float = 1.0

var body: RigidBody3D
var connected_body: Node3D
var local_transform: Node3D


func _ready() -> void:
	body = self
	if connected_body_path:
		connected_body = get_node(connected_body_path) as Node3D
	if local_transform_path:
		local_transform = get_node(local_transform_path) as Node3D


func _physics_process(_delta: float) -> void:
	if body == null or connected_body == null or weight == 0.0 or local_transform == null:
		return

	# Compute world positions
	var self_position: Vector3 = body.global_transform * local_anchor
	var other_position: Vector3 = connected_body.global_transform * local_connected_anchor
	var distance_adjust: float = clampf(1.0 - self_position.distance_to(other_position) * 2.0, 0.0, 1.0)
	other_position += local_transform.global_transform.basis * local_connected_aim_vector * distance_adjust

	# Aim rotation (local_aim_vector -> direction to target)
	var aim_dir: Vector3 = (other_position - self_position).normalized()
	var local_aim_world: Vector3 = body.global_transform.basis * local_aim_vector
	var quat_aim: Quaternion = Quaternion(local_aim_world, aim_dir)
	var fangle: float = quat_aim.get_angle()
	var faxis: Vector3 = quat_aim.get_axis()
	if fangle >= PI:
		fangle = TAU - fangle
		faxis = -faxis

	# Up alignment rotation
	var fup: Vector3 = local_aim_world - local_aim_world.dot(world_up_vector) * world_up_vector
	if fup.length() < 0.0001:
		fup = Vector3.ZERO
	else:
		fup = fup.normalized()

	var local_up_world: Vector3 = body.global_transform.basis * local_up_vector
	var proj_up: Vector3 = local_up_world - local_up_world.dot(fup) * fup
	if proj_up.length() < 0.0001:
		proj_up = Vector3.ZERO
	else:
		proj_up = proj_up.normalized()

	var quat_up: Quaternion = Quaternion(proj_up, world_up_vector)
	var uangle: float = quat_up.get_angle()
	var uaxis: Vector3 = quat_up.get_axis()
	if uangle >= PI:
		uangle = TAU - uangle
		uaxis = -uaxis

	var new_angular_velocity: Vector3 = uaxis * (uangle / softness) + faxis * (fangle / softness)
	body.apply_torque(new_angular_velocity * weight * spring_strength)