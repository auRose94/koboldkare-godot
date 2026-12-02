@tool
extends KoboldKareModdingProfile
## Modding profile for scenes. Replaces the Unity ScriptableObject.

## The mod scene to build/upload. In Unity this was SteamWorkshopItem.ModScene.
var mod_scene: Resource

func build() -> void:
	# Build the scene (network layer omitted for single-player)
	print("Building scene: ", mod_scene)

func upload() -> void:
	# Upload the scene (network layer omitted)
	print("Uploading scene: ", mod_scene)

func upload_content_only() -> void:
	# Upload content only (network layer omitted)
	print("Uploading content only: ", mod_scene)

func _on_validate() -> void:
	# Validate mod_scene if it has a validation method.
	if mod_scene and mod_scene.has_method("_on_validate"):
		mod_scene._on_validate()

# Detect property changes to trigger validation.
func _set_prop(property: StringName, value: Variant) -> bool:
	var result = false
	if result and property == &"mod_scene":
		_on_validate()
	return result
