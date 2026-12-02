extends RefCounted
class_name ILODConsumer

## Interface for objects that can consume LOD (Level of Detail) settings.
## In Godot, we use a base class with virtual methods to mimic an interface.

func set_lod(lod: int) -> void:
	pass

func get_position() -> Vector3:
	return Vector3.ZERO

func valid() -> bool:
	return false
