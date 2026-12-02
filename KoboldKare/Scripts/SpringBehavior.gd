extends RefCounted
class_name SpringBehavior

var spring_strength: float = 1.0
var damp_strength: float = 1.0

func _init(p_strength: float = 1.0, p_damp: float = 1.0) -> void:
	spring_strength = p_strength
	damp_strength = p_damp
