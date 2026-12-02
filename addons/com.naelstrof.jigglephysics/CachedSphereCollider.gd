## Ported Unity->Godot stub for CachedSphereCollider.
## Stub: compiles clean; behavior TODO.

class_name CachedSphereCollider
extends RefCounted

var collider: CollisionShape3D
var radius: float = 0.1

func _init(col: CollisionShape3D, r: float = 0.1) -> void:
	collider = col
	radius = r

func get_position() -> Vector3:
	return collider.global_position if collider != null else Vector3.ZERO