# ArrayPool.gd
# A simple array pooling utility for Godot 4.
# Ported from NetStack.Buffers.DefaultArrayPool<T> (Unity C#).

class_name ArrayPool
extends RefCounted

const DEFAULT_MAX_BUFFERS_PER_BUCKET: int = 10

static var _instance: ArrayPool = null
var _buckets: Dictionary = {}

static func get_instance() -> ArrayPool:
	if _instance == null:
		_instance = ArrayPool.new()
	return _instance

func _get_bucket(size: int) -> Bucket:
	if not _buckets.has(size):
		_buckets[size] = Bucket.new(size, DEFAULT_MAX_BUFFERS_PER_BUCKET)
	return _buckets[size]

static func rent(size: int) -> Array:
	var pool = get_instance()
	var bucket = pool._get_bucket(size)
	return bucket.rent()

static func return_array(array: Array) -> void:
	var pool = get_instance()
	var size = array.size()
	if not pool._buckets.has(size):
		return
	var bucket = pool._buckets[size]
	bucket.return_array(array)

# Inner class representing a pool of arrays with a fixed length.
class Bucket:
	var buffer_length: int
	var buffers: Array = []
	var max_buffers: int

	func _init(buffer_length: int, max_buffers: int) -> void:
		self.buffer_length = buffer_length
		self.max_buffers = max_buffers

	func rent() -> Array:
		if buffers.size() > 0:
			return buffers.pop_back()
		else:
			return _create_buffer()

	func _create_buffer() -> Array:
		var arr = []
		arr.resize(buffer_length)
		return arr

	func return_array(array: Array) -> void:
		if array.size() != buffer_length:
			push_error("Array length does not match bucket buffer_length")
			return
		if buffers.size() < max_buffers:
			buffers.push_back(array)