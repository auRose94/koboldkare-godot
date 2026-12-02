class_name DriverConstraint
extends Node3D

# DriverConstraint.gd
# Ported from Unity's DriverConstraint.cs

var body: RigidBody3D
var spring_strength: float = 10.0
var anchor: Vector3 = Vector3.ZERO
var forward_vector: Vector3 = Vector3.FORWARD
var up_vector: Vector3 = Vector3.UP
var softness: float = 1.0
var angle_spring_strength: float = 0.0
var damping_strength: float = 0.25
var apply_force_to_point: bool = false

var last_time: float = 0.0
var last_position: Vector3 = Vector3.ZERO
var current_time: float = 0.0
var current_position: Vector3 = Vector3.ZERO
var init: bool = false

func _ready():
	if body == null:
		body = get_node(".") as RigidBody3D
	# Initialize frame data if not already set
	if not init:
		var now = Time.get_ticks_msec() / 1000.0
		last_time = now
		current_time = now
		if body:
			last_position = body.global_position
			current_position = body.global_position
		init = true

func _physics_process(delta):
	if body == null:
		return

	# Transform anchor to world space
	var p1 = body.global_transform * anchor

	# Compute interpolation factor
	var now = Time.get_ticks_msec() / 1000.0
	var sample = now - last_time
	var diff = current_time - last_time
	if diff != 0.0:
		sample /= diff

	# Clamp sample to avoid extreme extrapolation
	sample = clamp(sample, -0.5, 1.5)

	# Interpolate target position (unclamped lerp)
	var p2 = last_position + (current_position - last_position) * sample

	# Compute connected velocity
	var connected_velocity = Vector3.ZERO
	if diff != 0.0:
		connected_velocity = (current_position - last_position) / diff

	var velocity_difference = body.linear_velocity - connected_velocity

	# Spring force
	var dir = (p2 - p1).normalized()
	var dist = p1.distance_to(p2) / softness
	var force = dir * (spring_strength * dist)

	# Angular spring
	if angle_spring_strength > 0:
		var fq = Quaternion(transform.basis.z, forward_vector)
		var uq = Quaternion(transform.basis.y, up_vector)
		var torque = Vector3(fq.x + uq.x, fq.y + uq.y, fq.z + uq.z)
		body.max_angular_velocity = 16.0
		body.angular_velocity = torque * angle_spring_strength

	# Apply force (ForceMode.Acceleration -> multiply by mass)
	var force_to_apply = force - velocity_difference * damping_strength
	if apply_force_to_point:
		body.apply_force(force_to_apply * body.mass, p1)
	else:
		body.apply_central_force(force_to_apply * body.mass)

func set_world_anchor(new_world_anchor: Vector3):
	last_time = current_time
	last_position = current_position
	current_time = Time.get_ticks_msec() / 1000.0
	current_position = new_world_anchor

func _exit_tree():
	if body != null:
		body.max_angular_velocity = 0.0  # Reset to default (Godot default is 0, but we set it to 16 earlier)
