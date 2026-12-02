extends Node3D
class_name IGrabbable
## Interface for grabbable objects.
## In this base class, methods should be overridden to implement grabbable behavior.
## The network layer (Photon) has been removed for single-player.

func can_grab(kobold: Node) -> bool:
	## Returns true if the kobold can grab this object.
	return false

func on_grab_rpc(kobold_id: int) -> void:
	## Called when the object is grabbed.
	pass

func on_release_rpc(kobold_id: int, velocity: Vector3) -> void:
	## Called when the object is released.
	pass

func grab_transform() -> Node3D:
	## Returns the transform to attach the grabbed object to.
	return self
