extends Node
class_name PlantDatabase

static var _plants: Array = []

static func get_plants() -> Array:
	return _plants

static func get_id(plant: Resource) -> int:
	for i in range(_plants.size()):
		if _plants[i] == plant:
			return i
	return -1

static func try_get_asset(id_or_name):
	for asset in _plants:
		if asset != null:
			if "id" in asset and asset.id == id_or_name:
				return asset
			if "localized_name" in asset and asset.localized_name == id_or_name:
				return asset
	return null
	return _plants

static func add_plant(plant: Resource) -> void:
	add_asset(plant)

static func add_asset(plant: Resource, stub = null) -> void:
	if plant != null and not _plants.has(plant):
		_plants.append(plant)

static func remove_asset(plant: Resource, stub = null) -> void:
	_plants.erase(plant)
