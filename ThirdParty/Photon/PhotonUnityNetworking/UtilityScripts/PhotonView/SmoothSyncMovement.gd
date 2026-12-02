extends Node3D
## SmoothSyncMovement.gd
## Simplified single-player version of the Unity SmoothSyncMovement script.
## Smoothly interpolates this node's position and rotation towards target values.

var smoothing_delay: float = 5.0
var target_position: Vector3 = Vector3.ZERO
var target_rotation: Quaternion = Quaternion.IDENTITY

func _ready() -> void:
    # Initialize target to current transform
    target_position = position
    target_rotation = quaternion

func _process(delta: float) -> void:
    # Smoothly move towards target
    position = position.lerp(target_position, delta * smoothing_delay)
    quaternion = quaternion.slerp(target_rotation, delta * smoothing_delay)

## Set the target position and rotation to interpolate towards.
func set_target(pos: Vector3, rot: Quaternion) -> void:
    target_position = pos
    target_rotation = rot