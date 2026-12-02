class_name Extensions
extends RefCounted

# Merges all keys from add_hash into target. Adds new keys and updates the values of existing keys.
static func merge(target: Dictionary, add_hash: Dictionary) -> void:
	if add_hash.is_empty() or target == add_hash:
		return
	for key in add_hash.keys():
		target[key] = add_hash[key]

# Merges only string-typed keys from add_hash into target.
static func merge_string_keys(target: Dictionary, add_hash: Dictionary) -> void:
	if add_hash.is_empty() or target == add_hash:
		return
	for key in add_hash.keys():
		if key is String:
			target[key] = add_hash[key]

# Returns a string representation of a Dictionary, including type information.
static func to_string_full(origin: Dictionary) -> String:
	var parts := []
	for key in origin.keys():
		var value = origin[key]
		parts.append("%s (%s) = %s (%s)" % [str(key), key.type_string(), str(value), value.type_string()])
	return "{" + ", ".join(parts) + "}"

# Returns a comma-separated string of an Array's elements.
static func to_string_full_array(data: Array) -> String:
	if data.is_empty():
		return "null"
	var parts := []
	for item in data:
		parts.append(str(item))
	return ", ".join(parts)

# Returns a new Dictionary containing only string-typed keys from original.
static func strip_to_string_keys(original: Dictionary) -> Dictionary:
	var target := {}
	for key in original.keys():
		if key is String:
			target[key] = original[key]
	return target

# Removes all keys with null values from the given Dictionary (modifies it in place).
static func strip_keys_with_null_values(original: Dictionary) -> void:
	var keys_to_remove := []
	for key in original.keys():
		if original[key] == null:
			keys_to_remove.append(key)
	for key in keys_to_remove:
		original.erase(key)

# Checks if an integer is present in an Array of ints.
static func contains_int(target: Array, nr: int) -> bool:
	if target.is_empty():
		return false
	return target.has(nr)