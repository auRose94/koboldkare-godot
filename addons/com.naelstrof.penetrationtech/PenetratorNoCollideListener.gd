extends Node3D
# PenetratorNoCollideListener.gd
# This listener disables collisions between the penetrator's body and the penetrable's body during penetration.

@export var body: RigidBody3D  # The body to disable collisions for
var penetrable_body: RigidBody3D = null

func _ready() -> void:
    # Nothing to initialize here; body is set via inspector or code.
    pass

func on_penetration_start(penetrable: Node) -> void:
    # Get the penetrable's rigidbody (parent)
    penetrable_body = penetrable.get_parent() as RigidBody3D
    if penetrable_body == null:
        return
    # Ignore collisions between the two bodies
    body.add_collision_exception_with(penetrable_body)

func on_penetration_end(penetrable: Node) -> void:
    if penetrable != null and penetrable_body != null:
        body.remove_collision_exception_with(penetrable_body)
    penetrable_body = null

func assert_valid() -> void:
    if body == null:
        push_error("PenetratorNoCollideListener: body is null")