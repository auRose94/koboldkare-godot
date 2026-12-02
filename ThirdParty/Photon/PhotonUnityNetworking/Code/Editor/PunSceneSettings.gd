# PunSceneSettings.gd
# Converted from Unity C# Photon PunSceneSettings to Godot 4 GDScript.
# Simplified for single-player use; network layer omitted.

extends Resource
class_name PunSceneSettings

# Inner class for per-scene settings
class SceneSetting:
	extends Resource
	var scene_name: String = ""
	var min_view_id: int = 1

# List of per-scene settings
var min_view_id_per_scene: Array[SceneSetting] = []

# File name for the settings resource (optional, for saving/loading)
const SCENE_SETTINGS_FILE_NAME := "PunSceneSettings.tres"

# Static instance (simplified singleton pattern)
static var _instance: PunSceneSettings = null

static func get_instance() -> PunSceneSettings:
	if _instance == null:
		_instance = PunSceneSettings.new()
		# In a real project you might load from disk here
	return _instance

# Get the minimum view ID for a given scene name
static func min_view_id_for_scene(scene_name: String) -> int:
	if scene_name.is_empty():
		return 1
	var pss = get_instance()
	for setting in pss.min_view_id_per_scene:
		if setting.scene_name == scene_name:
			return setting.min_view_id
	return 1

# Add or update a scene setting
func set_scene_setting(scene_name: String, min_view_id: int) -> void:
	for setting in min_view_id_per_scene:
		if setting.scene_name == scene_name:
			setting.min_view_id = min_view_id
			return
	var new_setting := SceneSetting.new()
	new_setting.scene_name = scene_name
	new_setting.min_view_id = min_view_id
	min_view_id_per_scene.append(new_setting)

# Remove a scene setting
func remove_scene_setting(scene_name: String) -> void:
	for i in range(min_view_id_per_scene.size()):
		if min_view_id_per_scene[i].scene_name == scene_name:
			min_view_id_per_scene.remove_at(i)
			return

# Clear all settings
func clear() -> void:
	min_view_id_per_scene.clear()