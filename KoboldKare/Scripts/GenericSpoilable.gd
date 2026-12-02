extends Node3D
class_name GenericSpoilable

# Simplified from Unity's MonoBehaviourPun + ISpoilable.
# Network layer omitted; this is a single-player Godot port.

func _ready():
	# Register with the global SpoilableHandler (autoload).
	SpoilableHandler.add_spoilable(self)

func _exit_tree():
	# Unregister when leaving the scene tree.
	SpoilableHandler.remove_spoilable(self)

func on_spoil():
	# Called when the object is spoiled. Destroy it.
	queue_free()
