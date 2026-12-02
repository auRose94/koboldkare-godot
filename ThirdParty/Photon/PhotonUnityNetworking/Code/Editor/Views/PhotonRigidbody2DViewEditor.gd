extends Node
class_name PhotonRigidbody2DViewEditor

# Simplified conversion of the Unity editor script for PhotonRigidbody2DView.
# Since network is omitted, this script provides properties and methods to manage
# teleport and synchronization settings for a RigidBody2D.

var teleport_enabled: bool = false
var teleport_if_distance_greater_than: float = 0.0
var synchronize_velocity: bool = true
var synchronize_angular_velocity: bool = true

func set_teleport_enabled(enabled: bool):
    teleport_enabled = enabled

func set_teleport_distance(distance: float):
    teleport_if_distance_greater_than = distance

func set_sync_velocity(sync: bool):
    synchronize_velocity = sync

func set_sync_angular_velocity(sync: bool):
    synchronize_angular_velocity = sync

func apply_settings():
    # Apply the settings to the parent RigidBody2D if present.
    var parent = get_parent()
    if parent and parent is RigidBody2D:
        parent.set_meta("teleport_enabled", teleport_enabled)
        parent.set_meta("teleport_if_distance_greater_than", teleport_if_distance_greater_than)
        parent.set_meta("synchronize_velocity", synchronize_velocity)
        parent.set_meta("synchronize_angular_velocity", synchronize_angular_velocity)