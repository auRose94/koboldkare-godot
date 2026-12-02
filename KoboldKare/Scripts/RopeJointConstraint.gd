extends Node3D

## Represents a physical constraint point between two bodies.
## In Unity, it was `JointConstraint`.
@export var connection_anchor: Vector3 = Vector3.ZERO


# Corresponds to connectedBody in Unity (needs a physical body reference)
@export var connection_body: Node3D = null;

# Original anchor point for the spring joint
@export var local_anchor: Vector3 = global_position; # This is the node's current position relative to its parent.


@export var stiffness: Resource = null
var spring_strength: float = 1.0

@export var dampening_strength: Resource = null

@export var max_distance: Resource = null