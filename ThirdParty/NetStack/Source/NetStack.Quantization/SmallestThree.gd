class_name SmallestThree
extends RefCounted

const SMALLEST_THREE_UNPACK = 0.70710678118654752440084436210485 + 0.0000001
const SMALLEST_THREE_PACK = 1.0 / SMALLEST_THREE_UNPACK

class QuantizedQuaternion:
	var m: int
	var a: int
	var b: int
	var c: int

	func _init(p_m: int, p_a: int, p_b: int, p_c: int):
		m = p_m
		a = p_a
		b = p_b
		c = p_c

static func quantize(quaternion: Quaternion, bits_per_element: int = 12) -> QuantizedQuaternion:
	var half_range: int = 1 << (bits_per_element - 1)
	var packer: float = SMALLEST_THREE_PACK * half_range
	var max_value: float = -INF
	var sign_minus: bool = false
	var m: int = 0
	var a: int = 0
	var b: int = 0
	var c: int = 0

	# Find the largest absolute component
	for i in range(4):
		var element: float = 0.0
		match i:
			0:
				element = quaternion.x
			1:
				element = quaternion.y
			2:
				element = quaternion.z
			3:
				element = quaternion.w
		var abs_val: float = abs(element)
		if abs_val > max_value:
			sign_minus = (element < 0.0)
			m = i
			max_value = abs_val

	var af: float = 0.0
	var bf: float = 0.0
	var cf: float = 0.0
	match m:
		0:
			af = quaternion.y
			bf = quaternion.z
			cf = quaternion.w
		1:
			af = quaternion.x
			bf = quaternion.z
			cf = quaternion.w
		2:
			af = quaternion.x
			bf = quaternion.y
			cf = quaternion.w
		_:
			af = quaternion.x
			bf = quaternion.y
			cf = quaternion.z

	if sign_minus:
		a = int((-af * packer) + half_range)
		b = int((-bf * packer) + half_range)
		c = int((-cf * packer) + half_range)
	else:
		a = int((af * packer) + half_range)
		b = int((bf * packer) + half_range)
		c = int((cf * packer) + half_range)

	return QuantizedQuaternion.new(m, a, b, c)

static func dequantize(data: QuantizedQuaternion, bits_per_element: int = 12) -> Quaternion:
	var half_range: int = 1 << (bits_per_element - 1)
	var unpacker: float = SMALLEST_THREE_UNPACK * (1.0 / half_range)
	var m: int = data.m
	var ai: int = data.a - half_range
	var bi: int = data.b - half_range
	var ci: int = data.c - half_range

	var a: float = ai * unpacker
	var b: float = bi * unpacker
	var c: float = ci * unpacker

	var d: float = sqrt(1.0 - (a * a + b * b + c * c))

	match m:
		0:
			return Quaternion(d, a, b, c)
		1:
			return Quaternion(a, d, b, c)
		2:
			return Quaternion(a, b, d, c)
		_:
			return Quaternion(a, b, c, d)