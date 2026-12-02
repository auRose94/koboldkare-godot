class_name AngleLimitJoint
extends Node
## A joint that applies torque to align the local axes of two rigid bodies.

@export var body: RigidBody3D
@export var connected_body: RigidBody3D
@export var connected_transform: Node3D
@export var local_anchor: Vector3
@export var local_connected_anchor: Vector3
@export var local_connected_up_vector: Vector3 = Vector3.UP
@export var local_aim_vector: Vector3 = Vector3.FORWARD
@export var local_up_vector: Vector3 = Vector3.UP
@export var local_connected_aim_vector: Vector3 = Vector3.FORWARD
@export var spring_strength: float = 1.0
@export var damp_strength: float = 1.0
@export var softness: float = 360.0

func _ready():
    if body == null:
        body = get_parent() as RigidBody3D
    if connected_transform == null and connected_body != null:
        connected_transform = connected_body
    if connected_body == null and connected_transform != null:
        connected_body = connected_transform as RigidBody3D

func _physics_process(_delta):
    if body == null or connected_body == null:
        return

    # Convert local directions to world space
    var dir = body.global_transform.basis * local_aim_vector
    var other_dir = connected_transform.global_transform.basis * local_connected_aim_vector
    var connected_up = connected_transform.global_transform.basis * local_connected_up_vector

    # First rotation: align aim vectors
    var q = Quaternion(dir.cross(other_dir).normalized(), dir.angle_to(other_dir))
    var fangle = q.get_angle()
    var faxis = q.get_axis()
    if fangle >= PI:
        fangle = TAU - fangle
        faxis = -faxis

    # Second rotation: align up vectors, projected onto the plane perpendicular to connected_up
    var fup = project_on_plane(dir, connected_up)
    var body_up = body.global_transform.basis * local_up_vector
    var projected_up = project_on_plane(body_up, fup.normalized).normalized
    var q2 = Quaternion(projected_up.cross(connected_up).normalized(), projected_up.angle_to(connected_up))
    var uangle = q2.get_angle()
    var uaxis = q2.get_axis()
    if uangle >= PI:
        uangle = TAU - uangle
        uaxis = -uaxis

    # Desired angular velocity from spring
    var wanted_ang_vel = faxis * (fangle / softness) + uaxis * (uangle / softness)
    var torque = wanted_ang_vel * spring_strength
    body.apply_torque(torque * body.mass)

## Projects a vector onto a plane defined by a normal.
func project_on_plane(vec: Vector3, normal: Vector3) -> Vector3:
    return vec - vec.dot(normal) * normal