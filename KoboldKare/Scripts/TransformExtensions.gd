extends RefCounted
class_name TransformExtensions

static func forward(transform: Transform3D) -> Vector3:
	return -transform.basis.z

static func up(transform: Transform3D) -> Vector3:
	return transform.basis.y

static func right(transform: Transform3D) -> Vector3:
	return transform.basis.x

static func position(transform: Transform3D) -> Vector3:
	return transform.origin
