extends RefCounted
# ConfigurableJointData - A Godot 4 port of Unity's ConfigurableJointData.
# This class stores joint configuration data and can apply it to a Generic6DOFJoint3D node.

# Motion types (matching Unity's ConfigurableJointMotion)
enum Motion { FREE = 0, LIMITED = 1, LOCKED = 2 }

# Projection modes (matching Unity's JointProjectionMode)
enum ProjectionMode { NONE = 0, POSITION = 1, VELOCITY = 2, POSITION_AND_ROTATION = 3 }

# Rotation drive modes (matching Unity's RotationDriveMode)
enum RotationDriveMode { XY_AND_Z = 0, SLERP = 1 }

# Joint drive data (stiffness, damping, max_force)
class JointDrive:
	var stiffness: float = 0.0
	var damping: float = 0.0
	var max_force: float = 0.0

	func _init(p_stiffness: float = 0.0, p_damping: float = 0.0, p_max_force: float = 0.0) -> void:
		stiffness = p_stiffness
		damping = p_damping
		max_force = p_max_force

# Soft joint limit (limit, bounciness, contact_distance)
class SoftJointLimit:
	var limit: float = 0.0
	var bounciness: float = 0.0
	var contact_distance: float = 0.0

	func _init(p_limit: float = 0.0, p_bounciness: float = 0.0, p_contact_distance: float = 0.0) -> void:
		limit = p_limit
		bounciness = p_bounciness
		contact_distance = p_contact_distance

# Soft joint limit spring (spring, damper)
class SoftJointLimitSpring:
	var spring: float = 0.0
	var damper: float = 0.0

	func _init(p_spring: float = 0.0, p_damper: float = 0.0) -> void:
		spring = p_spring
		damper = p_damper

# Main class
var game_object: Node3D
var angular_x_motion: int = Motion.FREE
var angular_y_motion: int = Motion.FREE
var angular_z_motion: int = Motion.FREE
var angular_x_drive: JointDrive = JointDrive.new()
var angular_yz_drive: JointDrive = JointDrive.new()
var x_motion: int = Motion.FREE
var y_motion: int = Motion.FREE
var z_motion: int = Motion.FREE
var x_drive: JointDrive = JointDrive.new()
var y_drive: JointDrive = JointDrive.new()
var z_drive: JointDrive = JointDrive.new()
var connected_body: RigidBody3D = null
var auto_configure_connected_anchor: bool = false
var anchor: Vector3 = Vector3.ZERO
var connected_anchor: Vector3 = Vector3.ZERO
var configured_in_world_space: bool = false
var axis: Vector3 = Vector3(1, 0, 0)
var secondary_axis: Vector3 = Vector3(0, 1, 0)
var angular_x_limit_spring: SoftJointLimitSpring = SoftJointLimitSpring.new()
var angular_yz_limit_spring: SoftJointLimitSpring = SoftJointLimitSpring.new()
var linear_limit_spring: SoftJointLimitSpring = SoftJointLimitSpring.new()
var mass_scale: float = 1.0
var connected_mass_scale: float = 1.0
var break_force: float = 0.0
var break_torque: float = 0.0
var low_angular_x_limit: SoftJointLimit = SoftJointLimit.new()
var high_angular_x_limit: SoftJointLimit = SoftJointLimit.new()
var linear_limit: SoftJointLimit = SoftJointLimit.new()
var angular_y_limit: SoftJointLimit = SoftJointLimit.new()
var angular_z_limit: SoftJointLimit = SoftJointLimit.new()
var swap_bodies: bool = false
var enable_collision: bool = false
var enable_preprocessing: bool = true
var slerp_drive: JointDrive = JointDrive.new()
var target_position: Vector3 = Vector3.ZERO
var target_velocity: Vector3 = Vector3.ZERO
var target_angular_velocity: Vector3 = Vector3.ZERO
var target_rotation: Quaternion = Quaternion.IDENTITY
var projection_mode: int = ProjectionMode.NONE
var projection_angle: float = 0.0
var projection_distance: float = 0.0
var rotation_drive_mode: int = RotationDriveMode.XY_AND_Z

# Constructor from a Generic6DOFJoint3D
func _init(joint: Generic6DOFJoint3D = null) -> void:
	if joint != null:
		copy_from_joint(joint)

# Copy properties from an existing Generic6DOFJoint3D
func copy_from_joint(joint: Generic6DOFJoint3D) -> void:
	game_object = joint.get_parent() as Node3D
	angular_x_motion = joint.angular_x_motion
	angular_y_motion = joint.angular_y_motion
	angular_z_motion = joint.angular_z_motion
	angular_x_drive = JointDrive.new(joint.angular_spring_x_stiffness, joint.angular_spring_x_damping, 0.0)
	angular_yz_drive = JointDrive.new(joint.angular_spring_y_stiffness, joint.angular_spring_y_damping, 0.0)
	x_motion = joint.linear_x_motion
	y_motion = joint.linear_y_motion
	z_motion = joint.linear_z_motion
	x_drive = JointDrive.new(joint.linear_spring_x_stiffness, joint.linear_spring_x_damping, 0.0)
	y_drive = JointDrive.new(joint.linear_spring_y_stiffness, joint.linear_spring_y_damping, 0.0)
	z_drive = JointDrive.new(joint.linear_spring_z_stiffness, joint.linear_spring_z_damping, 0.0)
	connected_body = joint.get_node_or_null(joint.node_b) as RigidBody3D
	auto_configure_connected_anchor = false
	anchor = joint.position
	connected_anchor = joint.position
	configured_in_world_space = false
	axis = Vector3(1, 0, 0)
	secondary_axis = Vector3(0, 1, 0)
	angular_x_limit_spring = SoftJointLimitSpring.new(joint.angular_spring_x_stiffness, joint.angular_spring_x_damping)
	angular_yz_limit_spring = SoftJointLimitSpring.new(joint.angular_spring_y_stiffness, joint.angular_spring_y_damping)
	linear_limit_spring = SoftJointLimitSpring.new(joint.linear_spring_x_stiffness, joint.linear_spring_x_damping)
	mass_scale = 1.0
	connected_mass_scale = 1.0
	break_force = joint.break_force
	break_torque = joint.break_torque
	low_angular_x_limit = SoftJointLimit.new(joint.angular_limit_x_lower, 0.0, 0.0)
	high_angular_x_limit = SoftJointLimit.new(joint.angular_limit_x_upper, 0.0, 0.0)
	linear_limit = SoftJointLimit.new(joint.linear_limit_x_upper, 0.0, 0.0)
	angular_y_limit = SoftJointLimit.new(joint.angular_limit_y_upper, 0.0, 0.0)
	angular_z_limit = SoftJointLimit.new(joint.angular_limit_z_upper, 0.0, 0.0)
	swap_bodies = false
	enable_collision = not joint.exclude_nodes_from_collision
	enable_preprocessing = true
	slerp_drive = JointDrive.new()
	target_position = Vector3.ZERO
	target_velocity = Vector3.ZERO
	target_angular_velocity = Vector3.ZERO
	target_rotation = Quaternion.IDENTITY
	projection_mode = ProjectionMode.NONE
	projection_angle = 0.0
	projection_distance = 0.0
	rotation_drive_mode = RotationDriveMode.XY_AND_Z

# Apply this data to a Generic6DOFJoint3D and return it
func apply(connected_body_override: RigidBody3D = null) -> Generic6DOFJoint3D:
	if game_object == null:
		push_error("ConfigurableJointData: game_object is null, cannot apply joint.")
		return null

	var joint := Generic6DOFJoint3D.new()
	game_object.add_child(joint)

	# Set node references
	joint.node_a = game_object.get_path()
	joint.node_b = connected_body_override.get_path() if connected_body_override != null else (connected_body.get_path() if connected_body != null else NodePath())

	# Motion types
	joint.angular_x_motion = angular_x_motion
	joint.angular_y_motion = angular_y_motion
	joint.angular_z_motion = angular_z_motion
	joint.linear_x_motion = x_motion
	joint.linear_y_motion = y_motion
	joint.linear_z_motion = z_motion

	# Drives (springs)
	joint.angular_spring_x_enabled = angular_x_drive.stiffness != 0.0 or angular_x_drive.damping != 0.0
	joint.angular_spring_x_stiffness = angular_x_drive.stiffness
	joint.angular_spring_x_damping = angular_x_drive.damping
	joint.angular_spring_y_enabled = angular_yz_drive.stiffness != 0.0 or angular_yz_drive.damping != 0.0
	joint.angular_spring_y_stiffness = angular_yz_drive.stiffness
	joint.angular_spring_y_damping = angular_yz_drive.damping
	joint.angular_spring_z_enabled = angular_yz_drive.stiffness != 0.0 or angular_yz_drive.damping != 0.0
	joint.angular_spring_z_stiffness = angular_yz_drive.stiffness
	joint.angular_spring_z_damping = angular_yz_drive.damping

	joint.linear_spring_x_enabled = x_drive.stiffness != 0.0 or x_drive.damping != 0.0
	joint.linear_spring_x_stiffness = x_drive.stiffness
	joint.linear_spring_x_damping = x_drive.damping
	joint.linear_spring_y_enabled = y_drive.stiffness != 0.0 or y_drive.damping != 0.0
	joint.linear_spring_y_stiffness = y_drive.stiffness
	joint.linear_spring_y_damping = y_drive.damping
	joint.linear_spring_z_enabled = z_drive.stiffness != 0.0 or z_drive.damping != 0.0
	joint.linear_spring_z_stiffness = z_drive.stiffness
	joint.linear_spring_z_damping = z_drive.damping

	# Limits
	joint.angular_limit_x_enabled = angular_x_motion == Motion.LIMITED
	joint.angular_limit_x_lower = low_angular_x_limit.limit
	joint.angular_limit_x_upper = high_angular_x_limit.limit
	joint.angular_limit_x_restitution = low_angular_x_limit.bounciness
	joint.angular_limit_x_softness = low_angular_x_limit.contact_distance

	joint.angular_limit_y_enabled = angular_y_motion == Motion.LIMITED
	joint.angular_limit_y_lower = -angular_y_limit.limit
	joint.angular_limit_y_upper = angular_y_limit.limit
	joint.angular_limit_y_restitution = angular_y_limit.bounciness
	joint.angular_limit_y_softness = angular_y_limit.contact_distance

	joint.angular_limit_z_enabled = angular_z_motion == Motion.LIMITED
	joint.angular_limit_z_lower = -angular_z_limit.limit
	joint.angular_limit_z_upper = angular_z_limit.limit
	joint.angular_limit_z_restitution = angular_z_limit.bounciness
	joint.angular_limit_z_softness = angular_z_limit.contact_distance

	joint.linear_limit_x_enabled = x_motion == Motion.LIMITED
	joint.linear_limit_x_lower = -linear_limit.limit
	joint.linear_limit_x_upper = linear_limit.limit
	joint.linear_limit_x_restitution = linear_limit.bounciness
	joint.linear_limit_x_softness = linear_limit.contact_distance

	joint.linear_limit_y_enabled = y_motion == Motion.LIMITED
	joint.linear_limit_y_lower = -linear_limit.limit
	joint.linear_limit_y_upper = linear_limit.limit
	joint.linear_limit_y_restitution = linear_limit.bounciness
	joint.linear_limit_y_softness = linear_limit.contact_distance

	joint.linear_limit_z_enabled = z_motion == Motion.LIMITED
	joint.linear_limit_z_lower = -linear_limit.limit
	joint.linear_limit_z_upper = linear_limit.limit
	joint.linear_limit_z_restitution = linear_limit.bounciness
	joint.linear_limit_z_softness = linear_limit.contact_distance

	# Limit springs
	joint.angular_spring_x_enabled = angular_x_limit_spring.spring != 0.0 or angular_x_limit_spring.damper != 0.0
	joint.angular_spring_x_stiffness = angular_x_limit_spring.spring
	joint.angular_spring_x_damping = angular_x_limit_spring.damper
	joint.angular_spring_y_enabled = angular_yz_limit_spring.spring != 0.0 or angular_yz_limit_spring.damper != 0.0
	joint.angular_spring_y_stiffness = angular_yz_limit_spring.spring
	joint.angular_spring_y_damping = angular_yz_limit_spring.damper
	joint.angular_spring_z_enabled = angular_yz_limit_spring.spring != 0.0 or angular_yz_limit_spring.damper != 0.0
	joint.angular_spring_z_stiffness = angular_yz_limit_spring.spring
	joint.angular_spring_z_damping = angular_yz_limit_spring.damper

	joint.linear_spring_x_enabled = linear_limit_spring.spring != 0.0 or linear_limit_spring.damper != 0.0
	joint.linear_spring_x_stiffness = linear_limit_spring.spring
	joint.linear_spring_x_damping = linear_limit_spring.damper
	joint.linear_spring_y_enabled = linear_limit_spring.spring != 0.0 or linear_limit_spring.damper != 0.0
	joint.linear_spring_y_stiffness = linear_limit_spring.spring
	joint.linear_spring_y_damping = linear_limit_spring.damper
	joint.linear_spring_z_enabled = linear_limit_spring.spring != 0.0 or linear_limit_spring.damper != 0.0
	joint.linear_spring_z_stiffness = linear_limit_spring.spring
	joint.linear_spring_z_damping = linear_limit_spring.damper

	# Anchors
	if configured_in_world_space:
		joint.global_position = anchor
	else:
		joint.position = anchor
	# Connected anchor is set via node_b's local position? We'll approximate.
	if connected_body != null:
		joint.global_position = anchor
		# In Godot, the joint's transform is the anchor relative to node_a.
		# We'll set the joint's position to the anchor in node_a's local space.
		if not configured_in_world_space:
			joint.position = anchor
		else:
			joint.global_position = anchor
		# For connected anchor, we can set node_b's position? Not directly.
		# We'll rely on the joint's transform and node_b's transform.

	# Break force and torque
	joint.break_force = break_force
	joint.break_torque = break_torque

	# Collision
	joint.exclude_nodes_from_collision = not enable_collision

	# Mass scale (not directly available, we can set on bodies?)
	# Godot doesn't have mass_scale on joints, but we can set on bodies.
	# We'll ignore for now.

	# Target properties (not directly supported in Generic6DOFJoint3D, but we can store)
	# These are not used in Godot's joint system, so we skip.

	# Projection mode (not directly supported, we can set some parameters)
	# We'll ignore.

	# Rotation drive mode (not directly supported, we can set angular spring mode?)
	# We'll ignore.

	return joint
