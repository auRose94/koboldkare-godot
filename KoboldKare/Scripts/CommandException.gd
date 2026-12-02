extends RefCounted
class_name CommandException

var message: String = ""

func _init(p_message: String = "") -> void:
	message = p_message
