extends RefCounted
# SampledObjectQueue - a simplified port of PhotonStreamQueue for Godot 4.
# This class samples object states at a given rate and stores them in a queue.
# It can be used to batch updates or for interpolation, without network serialization.

var sample_rate: int
var sample_count: int = 0
var objects_per_sample: int = -1
var last_sample_time: float = -INF
var last_frame_count: int = -1
var next_object_index: int = -1
var objects: Array = []
var is_writing: bool = false


func _init(rate: int) -> void:
	sample_rate = rate


func _begin_write_package() -> void:
	# If not enough time has passed since the last sample, don't write
	var current_time: float = Time.get_ticks_msec() / 1000.0
	if current_time < last_sample_time + 1.0 / sample_rate:
		is_writing = false
		return

	if sample_count == 1:
		objects_per_sample = objects.size()
	elif sample_count > 1:
		if objects.size() / sample_count != objects_per_sample:
			push_warning("The number of objects sent via a SampledObjectQueue has to be the same each frame")
			push_warning("Objects in List: %d / Sample Count: %d = %d != %d" % [objects.size(), sample_count, objects.size() / sample_count, objects_per_sample])

	is_writing = true
	sample_count += 1
	last_sample_time = current_time


func reset() -> void:
	sample_count = 0
	objects_per_sample = -1
	last_sample_time = -INF
	last_frame_count = -1
	objects.clear()
	next_object_index = -1


func send_next(obj: Variant) -> void:
	var current_frame: int = Engine.get_process_frames()
	if current_frame != last_frame_count:
		_begin_write_package()
	last_frame_count = current_frame

	if not is_writing:
		return

	objects.append(obj)


func has_queued_objects() -> bool:
	return next_object_index != -1


func receive_next() -> Variant:
	if next_object_index == -1:
		return null

	if next_object_index >= objects.size():
		next_object_index -= objects_per_sample

	var obj: Variant = objects[next_object_index]
	next_object_index += 1
	return obj