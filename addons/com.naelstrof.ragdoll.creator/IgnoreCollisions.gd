extends Node3D
class_name IgnoreCollisions

@export var group_a: Array[Node3D]
@export var group_b: Array[Node3D]

func _ready() -> void:
	for a in group_a:
		if a is CollisionObject3D:
			for b in group_b:
				if b is CollisionObject3D:
					a.add_collision_exception_with(b)