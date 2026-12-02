extends RefCounted

class_name IAdvancedInteractable

## This script defines an interface-like base class for advanced interactables.
## Subclasses should override the following virtual methods to provide custom behavior.

func interact_to(world_position: Vector3, world_rotation: Quaternion) -> void:
	"""
	This method is called when the object is interacted with at a specific world position
	and rotation. Override in subclasses to implement interaction logic.
	"""
	pass

func on_interact(kobold):
	"""
	Called when a Kobold instance starts interacting with this object.
	The `kobold` parameter should be an instance of the Kobold class.
	Override in subclasses to handle interaction initiation.
	"""
	pass

func get_transform() -> Transform3D:
	"""
	Returns the transform of the object. Override if the object has a custom transform source.
	"""
	return Transform3D()

func get_game_object() -> RefCounted:
	"""
	Returns the node representing this interactable in the scene tree.
	Override if the object is represented by a different node type.
	"""
	return self

func on_end_interact() -> void:
	"""
	This method is called when interaction with the object ends.
	Override in subclasses to handle cleanup or state reset.
	"""
	pass

func physics_grabbable() -> bool:
	"""
	Returns true if the object can be grabbed via physics interactions.
	Default implementation returns false. Override as needed.
	"""
	return false