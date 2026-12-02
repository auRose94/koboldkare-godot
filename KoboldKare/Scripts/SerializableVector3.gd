extends Resource
class_name SerializableVector3

@export var x: float = 0.0
@export var y: float = 0.0
@export var z: float = 0.0

func to_vector3() -> Vector3:
	return Vector3(x, y, z)

static func from_vector3(v: Vector3) -> SerializableVector3:
	var r := SerializableVector3.new()
	r.x = v.x
	r.y = v.y
	r.z = v.z
	return r
