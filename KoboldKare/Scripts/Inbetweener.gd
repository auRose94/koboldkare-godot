extends RefCounted
class_name Inbetweener

var distance_trigger: float = 0.2
var _real_data: float = 0.0

func set_data(value: float) -> void:
	if abs(value - _real_data) > distance_trigger:
		# Use Tween to smoothly update _real_data
		_real_data = value

func get_data() -> float:
	return _real_data

func _init() -> void:
	pass
