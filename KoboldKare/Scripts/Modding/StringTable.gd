extends Resource
class_name StringTable

var entries: Dictionary = {}

func get_string(key: String) -> String:
	return entries.get(key, key)
