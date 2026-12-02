# SerializableHashSet.gd
# Converted from Unity C# SerializableHashSet<T> to GDScript.
# This class provides a hash set with a serializable list of values.
# It uses a Dictionary for O(1) lookup and an Array for serialization.
# In Godot, we can export the values array and rebuild the hash set on load.

class_name SerializableHashSet
extends RefCounted

## The list of values, serialized by Godot.
@export var values: Array = []

## Internal hash set for fast lookup.
var _hash_set: Dictionary = {}


func _init() -> void:
	# Rebuild hash set from values if they were loaded from a saved scene.
	on_after_deserialize()


## Adds an item to the set if it's not already present.
func add(item: Variant) -> void:
	if not _hash_set.has(item):
		_hash_set[item] = true
		values.append(item)


## Returns true if the item is in the set.
func contains(item: Variant) -> bool:
	return _hash_set.has(item)


## Removes an item from the set if it exists.
func erase(item: Variant) -> void:
	if _hash_set.has(item):
		_hash_set.erase(item)
		values.erase(item)


## Returns the number of items in the set.
func size() -> int:
	return values.size()


## Clears all items from the set.
func clear() -> void:
	_hash_set.clear()
	values.clear()


## Prepares the set for serialization by syncing the values array.
func on_before_serialize() -> void:
	values = _hash_set.keys()


## Rebuilds the hash set from the values array (called after deserialization).
func on_after_deserialize() -> void:
	_hash_set.clear()
	for item in values:
		_hash_set[item] = true