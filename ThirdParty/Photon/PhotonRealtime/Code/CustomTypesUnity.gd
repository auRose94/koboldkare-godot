class_name CustomTypesGodot
extends RefCounted

static func serialize_vector3(vec: Vector3) -> PackedByteArray:
	var bytes = PackedByteArray()
	bytes.resize(12)
	bytes.encode_float(0, vec.x)
	bytes.encode_float(4, vec.y)
	bytes.encode_float(8, vec.z)
	return bytes

static func deserialize_vector3(bytes: PackedByteArray) -> Vector3:
	var x = bytes.decode_float(0)
	var y = bytes.decode_float(4)
	var z = bytes.decode_float(8)
	return Vector3(x, y, z)

static func serialize_vector2(vec: Vector2) -> PackedByteArray:
	var bytes = PackedByteArray()
	bytes.resize(8)
	bytes.encode_float(0, vec.x)
	bytes.encode_float(4, vec.y)
	return bytes

static func deserialize_vector2(bytes: PackedByteArray) -> Vector2:
	var x = bytes.decode_float(0)
	var y = bytes.decode_float(4)
	return Vector2(x, y)

static func serialize_quaternion(quat: Quaternion) -> PackedByteArray:
	var bytes = PackedByteArray()
	bytes.resize(16)
	bytes.encode_float(0, quat.w)
	bytes.encode_float(4, quat.x)
	bytes.encode_float(8, quat.y)
	bytes.encode_float(12, quat.z)
	return bytes

static func deserialize_quaternion(bytes: PackedByteArray) -> Quaternion:
	var w = bytes.decode_float(0)
	var x = bytes.decode_float(4)
	var y = bytes.decode_float(8)
	var z = bytes.decode_float(12)
	return Quaternion(x, y, z, w)