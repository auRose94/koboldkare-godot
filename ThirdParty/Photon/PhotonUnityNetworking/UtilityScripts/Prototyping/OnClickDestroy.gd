extends Node3D

## Simplified single-player version of the Unity OnClickDestroy script.
## Attach to a CollisionObject3D (e.g., Area3D or PhysicsBody3D) with a collision shape.
## When clicked with the specified button and optional modifier key, the node is destroyed.

@export var button: MouseButton = MOUSE_BUTTON_LEFT
@export var modifier_key: Key = KEY_NONE
@export var destroy_by_rpc: bool = false  # Ignored in single-player mode

func _input_event(camera: Node, event: InputEvent, event_position: Vector3, normal: Vector3, shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == button:
		if modifier_key == KEY_NONE or Input.is_key_pressed(modifier_key):
			queue_free()