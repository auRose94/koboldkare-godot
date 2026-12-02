extends RefCounted
class_name PositionSignal

const MAX_CATCHUP_TIME := 0.1

class Frame:
	var position: Vector3
	var time: float

	func _init(p_position: Vector3, p_time: float) -> void:
		position = p_position
		time = p_time

var previous_frame: Frame
var current_frame: Frame

func _init(start_position: Vector3, time: float) -> void:
	current_frame = Frame.new(start_position, time)
	previous_frame = Frame.new(start_position, time)

func set_position(position: Vector3, time: float) -> void:
	previous_frame = current_frame
	current_frame = Frame.new(position, time)

func offset_signal(offset: Vector3) -> void:
	previous_frame = Frame.new(previous_frame.position + offset, previous_frame.time)
	current_frame = Frame.new(current_frame.position + offset, current_frame.time)

func flatten_signal(time: float, position: Vector3) -> void:
	previous_frame = Frame.new(position, time - MAX_CATCHUP_TIME * 2.0)
	current_frame = Frame.new(position, time - MAX_CATCHUP_TIME)

func get_current() -> Vector3:
	return current_frame.position

func get_previous() -> Vector3:
	return previous_frame.position

func sample_position(time: float) -> Vector3:
	var diff := current_frame.time - previous_frame.time
	if diff == 0.0:
		return previous_frame.position
	var t := (time - previous_frame.time) / diff
	# Unclamped lerp
	return previous_frame.position + (current_frame.position - previous_frame.position) * t