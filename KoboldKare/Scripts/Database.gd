extends Node
class_name Database
# Database.gd - A generic asset database for Godot 4.
# Ported from Unity's Database<T> MonoBehaviour, simplified for single-player.

static var instance: Database = null

# Inner class to hold an object and its load priority (simplified mod stub)
class ObjectStubPair:
	var obj: Resource
	var stub: int  # Simplified load priority (higher loads later)

	func _init(p_obj: Resource = null, p_stub: int = 0):
		obj = p_obj
		stub = p_stub

	func get_represented_by_stub(b: int) -> bool:
		# Simplified comparison: just check if stubs are equal
		return stub == b

# Inner class to hold a key and its list of ObjectStubPair
class AssetKeyPair:
	var key: String
	var value: Array[ObjectStubPair] = []

	func _init(p_key: String = ""):
		key = p_key

# Main assets list (array of AssetKeyPair)
var assets: Array[AssetKeyPair] = []

func _ready():
	if instance != null and instance != self:
		queue_free()
		return
	instance = self

# Check if a key exists in the assets list
func _contains_key(name: String) -> bool:
	for pair in assets:
		if pair.key == name:
			return true
	return false

# Get the list of ObjectStubPair for a given key (returns empty array if not found)
func _try_get_list(name: String) -> Array[ObjectStubPair]:
	for pair in assets:
		if pair.key == name:
			return pair.value
	return []

# Static: Try to get an asset by its name. Returns the last added object for that key.
static func try_get_asset(name: String) -> Resource:
	if instance == null:
		return null
	for i in range(instance.assets.size()):
		if instance.assets[i].key == name:
			var list = instance.assets[i].value
			if list.size() > 0:
				return list[list.size() - 1].obj
			return null
	# Fallback: return the first asset's last object
	if instance.assets.size() > 0:
		var first_list = instance.assets[0].value
		if first_list.size() > 0:
			return first_list[first_list.size() - 1].obj
	return null

# Static: Try to get an asset by its index in the assets list
static func try_get_asset_by_id(id: int) -> Resource:
	if instance == null:
		return null
	if id < 0 or id >= instance.assets.size():
		if instance.assets.size() > 0:
			var first_list = instance.assets[0].value
			if first_list.size() > 0:
				return first_list[first_list.size() - 1].obj
		return null
	var list = instance.assets[id].value
	if list.size() > 0:
		return list[list.size() - 1].obj
	return null

# Static: Add an asset to the database
static func add_asset(new_asset: Resource, stub: int = 0):
	if instance == null:
		return
	var key := new_asset.resource_name if new_asset.resource_name != "" else new_asset.get_class()
	if not instance._contains_key(key):
		var new_pair = AssetKeyPair.new(key)
		instance.assets.append(new_pair)
		# Sort assets by key alphabetically
		instance.assets.sort_custom(func(a, b): return a.key < b.key)

	# Find the pair and add the object to its list
	for pair in instance.assets:
		if pair.key == key:
			pair.value.append(ObjectStubPair.new(new_asset, stub))
			# Sort the list by stub (load priority)
			pair.value.sort_custom(func(a, b): return a.stub < b.stub)
			break

# Static: Remove an asset from the database
static func remove_asset(new_asset: Resource, stub: int = 0):
	if instance == null:
		return
	var key := new_asset.resource_name if new_asset.resource_name != "" else new_asset.get_class()
	if not instance._contains_key(key):
		return
	for pair in instance.assets:
		if pair.key == key:
			for i in range(pair.value.size()):
				if pair.value[i].obj == new_asset and pair.value[i].stub == stub:
					pair.value.remove_at(i)
					break
			break
