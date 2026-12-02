extends Resource
class_name PlayableMap

# PlayableMap — ported from Unity PlayableMap.cs (ScriptableObject) to Godot 4.
# Represents a loadable map: title / preview / description plus the scene to
# load.  The C# Addressables + AssetBundle + ModManager stub machinery is
# replaced by a direct Godot scene path (res://...).  `load_scene()` changes
# the current scene, matching C# LoadAsync.

@export var title: String = ""
@export var preview: Texture2D = null
@export var description: String = ""
@export var scene_path: String = ""          # Godot scene (res://...) — C# unityScene
@export var bundle_path: String = ""         # C# bundlePath (mods only)
@export var bundle_asset_name: String = ""   # C# bundleAssetName (mods only)


func get_title() -> String:
	return title

func get_preview() -> Texture2D:
	return preview

func get_description() -> String:
	return description

func set_preview(new_preview: Texture2D) -> void:
	preview = new_preview

func set_from_bundle(path: String, asset_name: String, new_title: String, new_preview: Texture2D, new_description: String) -> void:
	bundle_path = path
	bundle_asset_name = asset_name
	title = new_title
	preview = new_preview
	description = new_description


func get_key() -> String:
	# C#: the Addressables key, or the scene name for bundled maps.
	if bundle_asset_name != "":
		return get_scene_name()
	return scene_path

func get_scene_name() -> String:
	# C#: unityScene.GetName() (or the bundled scene's file name).
	var raw := bundle_asset_name if bundle_asset_name != "" else scene_path
	var parts := raw.split("/")
	if parts.is_empty():
		return raw
	var last := parts[parts.size() - 1]
	return last.replace(".tscn", "").replace(".unity", "").replace(".scene", "")

func get_represented_by_key(key: String) -> bool:
	# C# GetRepresentedByKey.
	if bundle_asset_name == "":
		return key == get_key() or key == get_scene_name()
	return key == get_scene_name()


# C# LoadAsync — load the map's scene.  Godot equivalent: change the scene.
func get_scene_path() -> String:
	var path := scene_path
	if path == "":
		path = "res://KoboldKare/Maps/" + get_scene_name() + ".tscn"
	return path

func load_scene() -> void:
	var path := get_scene_path()
	if path == "":
		push_error("PlayableMap has no scene to load (scene_path is empty)")
		return
	var tree = Engine.get_main_loop()
	if tree is SceneTree:
		tree.change_scene_to_file(path)
	else:
		push_error("No active SceneTree to change scene in")
