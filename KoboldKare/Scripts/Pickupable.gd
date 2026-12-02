extends RigidBody3D
class_name Pickupable

## Pickupable - Godot 4 port of the Unity Pickupable.cs.
## The Unity component sits on the same GameObject as the Rigidbody; here the
## script extends RigidBody3D and `body` resolves to `self`.
## C# serialized UnityEvents OnPickup/OnDrop (plus the GameEventResponse lists
## merged in by GameEventSanitizer) are ported as the on_pickup/on_drop
## signals — connect responses to those signals.

signal on_pickup
signal on_drop

var body: RigidBody3D = null

func _ready() -> void:
	# C#: body = GetComponent<Rigidbody>() — same GameObject.
	body = self

## Called when the object is grabbed (C# OnGrab invokes onPickupResponses).
func on_grab() -> void:
	on_pickup.emit()

## Called when the object is released (C# OnRelease invokes onDropResponses).
func on_release() -> void:
	on_drop.emit()

func _physics_process(_delta: float) -> void:
	if body == null:
		return
	# C#: continuous collision detection only when moving fast (> 5 u/s), to
	# prevent tunneling; discrete otherwise.
	body.continuous_cd = body.linear_velocity.length() > 5.0
