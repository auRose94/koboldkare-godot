class_name SingletonScriptableObject
extends Resource
## Base class for singleton ScriptableObject-like resources.
## Subclasses should override RESOURCE_PATH and get_instance() to load their own asset.

const RESOURCE_PATH := "res://singletons/singleton.tres"

static var _instance: Resource = null

static func get_instance() -> Resource:
	if _instance == null:
		_instance = load(RESOURCE_PATH)
	return _instance