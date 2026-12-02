extends RefCounted

## Jiggle Physics namespace and enums.
enum JiggleUpdateMode { LATE_UPDATE, FIXED_UPDATE }

class IJiggleAdvancable:
	## Advance the jiggle simulation.
	func advance(dt: float, gravity: Vector3, time_as_double: float, time_as_double_one_step_back: float, sphere_collider: Node) -> void:
		pass

class IJiggleBlendable:
	var enabled: bool = true
	var blend: float = 1.0