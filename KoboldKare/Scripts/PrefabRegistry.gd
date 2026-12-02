extends RefCounted
class_name PrefabRegistry

# Stub registry for prefab references (Unity Addressables replacement).

static var _instance: PrefabRegistry = null

var _entries: Dictionary = {}

static func get_instance() -> PrefabRegistry:
	if _instance == null:
		_instance = PrefabRegistry.new()
	return _instance

func get_all_keys() -> Array:
	return _entries.keys()

func get_prefab(key: String) -> PackedScene:
	return _entries.get(key)

func register_prefab(key: String, prefab: PackedScene) -> void:
	_entries[key] = prefab