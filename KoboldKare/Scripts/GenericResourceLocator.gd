extends RefCounted
class_name GenericResourceLocator

# Ported from Unity's GenericResourceLocator<T> (Addressables IResourceLocator)
# Simplified for Godot 4: no generics, uses Object for provider, returns Dictionary.

var provider: Object
var id: String

func _init(id: String, provider: Object) -> void:
	self.id = id
	self.provider = provider

func get_locator_id() -> String:
	return id

func get_keys() -> Array:
	return provider.get_keys()

func locate(key: String, type: Object) -> Dictionary:
	var result = {
		"success": false,
		"locations": []
	}
	if provider.get_keys().has(key):
		result["success"] = true
		result["locations"].append({
			"key": key,
			"provider_id": provider.get_provider_id(),
			"type": type
		})
	return result
