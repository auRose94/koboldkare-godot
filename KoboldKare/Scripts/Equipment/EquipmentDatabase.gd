extends RefCounted
class_name EquipmentDatabase

static var _assets: Array = []

static func get_assets() -> Array:
	return _assets

static func get_asset_keys() -> Array:
	var keys: Array = []
	for asset in _assets:
		if asset != null and "name" in asset:
			keys.append(asset.name)
	return keys

static func try_get_asset(key: String) -> Resource:
	for asset in _assets:
		if asset != null and "name" in asset and str(asset.name) == key:
			return asset
	return null

static func get_id(asset: Resource) -> int:
	for i in range(_assets.size()):
		if _assets[i] == asset:
			return i
	return -1

static func add_asset(equipment: Resource, stub = null) -> void:
	if equipment != null and not _assets.has(equipment):
		_assets.append(equipment)

static func remove_asset(equipment: Resource, stub = null) -> void:
	_assets.erase(equipment)