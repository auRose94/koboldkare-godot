extends RefCounted
class_name SaveData

var path: String = ""
var modified_time: int = 0
var data: Dictionary = {}

func _init(p_path: String = "", p_modified: int = 0) -> void:
	path = p_path
	modified_time = p_modified

func get_path() -> String:
	return path

func get_modified_time() -> int:
	return modified_time

func get_data() -> Dictionary:
	return data
