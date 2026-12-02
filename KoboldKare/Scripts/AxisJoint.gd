extends RigidBody3D
class_name AxisJoint

@export var connected_body_path: NodePath
@export var local_forward_axis: Vector3 = Vector3.FORWARD
@export var local_anchor: Vector3 = Vector3.ZERO
@export var local_connected_anchor: Vector3 = Vector3.ZERO
@export var local_connected_axis: Vector3 = Vector3.FORWARD
@export var spring_strength: float = 70.0
@export var over_penetrate_strength: float = 10.0
@export var spring_damp: float = 0.0
@export var angle_damp: float = 0.0
@export var deflection_spring_strength: float = 60.0
@export var mass_ratio: float = 0.9
@export var deflection_forgiveness_degrees: float = 30.0
@export var axis_alignment_forgiveness_meters: float = 0.12
@export_range(0.0, 1.0) var weight: float = 1.0

var body: RigidBody3D
var connected_body: RigidBody3D

func _ready():
    body = self
    if connected_body_path:
        connected_body = get_node(connected_body_path) as RigidBody3D
    else:
        connected_body = null

func _physics_process(delta):
    if body == null or connected_body == null or is_equal_approx(weight, 0.0):
        return

    var hole_position: Vector3 = body.global_transform * local_anchor
    var dick_position: Vector3 = connected_body.global_transform * local_connected_anchor
    var dick_dir: Vector3 = connected_body.global_transform.basis * local_connected_axis
    var hole_dir: Vector3 = body.global_transform.basis * local_forward_axis

    var desired_hole_position: Vector3 = hole_position.project(dick_dir) + dick_position
    var dist: float = hole_position.distance_to(desired_hole_position)
    var dist_adjust: float = clampf(1.0 - dist, 0.0, 1.0)
    var dick_to_hole_dir: Vector3 = ((hole_position - hole_dir * dist_adjust) - (dick_position - dick_dir * dist_adjust)).normalized()

    # Damping forces
    var hole_vel: Vector3 = get_point_velocity(body, hole_position)
    var dick_vel: Vector3 = get_point_velocity(connected_body, desired_hole_position)
    body.apply_impulse((dick_vel - hole_vel) * spring_damp, hole_position)
    connected_body.apply_impulse((hole_vel - dick_vel) * spring_damp, desired_hole_position)
    body.angular_velocity -= body.angular_velocity * angle_damp

    # Face each other
    var bcross: Vector3 = hole_dir.cross(-dick_to_hole_dir)
    var bangle_diff: float = max(rad_to_deg(hole_dir.angle_to(-dick_to_hole_dir)) - deflection_forgiveness_degrees * dist, 0.0)
    body.apply_torque(bcross * bangle_diff * deflection_spring_strength * weight * 0.25)

    var dcross: Vector3 = dick_dir.cross(dick_to_hole_dir)
    var dangle_diff: float = max(rad_to_deg(dick_dir.angle_to(dick_to_hole_dir)) - deflection_forgiveness_degrees * dist, 0.0)
    connected_body.apply_torque(dcross * dangle_diff * deflection_spring_strength * weight)

    # Prevent over-penetration
    var dick_to_hole_real: Vector3 = hole_position - dick_position
    var dot: float = dick_to_hole_real.dot(dick_dir)
    if dot < 0.0:
        var over_penetration_force: Vector3 = dick_dir * dot
        body.apply_impulse(-over_penetration_force * over_penetrate_strength * weight * 0.5, hole_position)
        connected_body.apply_impulse(over_penetration_force * over_penetrate_strength * weight * 2.0, dick_position)

        desired_hole_position = dick_position
        var axis_direction: Vector3 = (desired_hole_position - hole_position).normalized()
        var axis_distance: float = (desired_hole_position - hole_position).length()
        var axis_force: Vector3 = axis_direction * axis_distance

        body.apply_force(axis_force * spring_strength * weight, hole_position)
        connected_body.apply_force(-axis_force * spring_strength * weight, desired_hole_position)
    else:
        var diff: Vector3 = desired_hole_position - hole_position
        var axis_force: Vector3 = (diff - diff.dot(dick_to_hole_real) * dick_to_hole_real).normalized() * max(diff.length() - axis_alignment_forgiveness_meters * dist, 0.0)
        body.apply_force(axis_force * spring_strength * weight, hole_position)
        connected_body.apply_force(-axis_force * spring_strength * weight, desired_hole_position)

func get_point_velocity(rb: RigidBody3D, point: Vector3) -> Vector3:
    var r = point - rb.global_position
    return rb.linear_velocity + rb.angular_velocity.cross(r)