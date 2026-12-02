class_name GenericProvider
extends RefCounted

var _id: String
var _objects: Dictionary = {}

func _init(id: String) -> void:
	_id = id

func get_provider_id() -> String:
	return _id

func get_keys() -> Array:
	return _objects.keys()

func can_provide(id: String) -> bool:
	return _objects.has(id)

func add(id: String, obj: Object) -> void:
	if not _objects.has(id):
		_objects[id] = []
	_objects[id].append(obj)

func remove(id: String, obj: Object) -> void:
	if _objects.has(id):
		var arr: Array = _objects[id]
		arr.erase(obj)
		if arr.is_empty():
			_objects.erase(id)

func provide(id: String) -> Object:
	if _objects.has(id):
		var arr: Array = _objects[id]
		if arr.size() > 0:
			return arr[-1]
	return null

func release(id: String, obj: Object) -> void:
	pass
