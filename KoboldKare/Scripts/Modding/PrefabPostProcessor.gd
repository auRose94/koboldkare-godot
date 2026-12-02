extends Node

# PrefabPostProcessor - Simplified Godot 4 port of the Unity script.
# Loads prefabs (PackedScene) from mod directories and registers them with a PrefabDatabase.
# Networked prefabs are omitted (single-player).

class ModInfo:
	var mod_id: String
	var assets: Dictionary  # JSON-like dictionary, e.g., {"prefabs": ["scene1", "scene2"]}

	func _init(id: String = "", asset_dict: Dictionary = {}) -> void:
		mod_id = id
		assets = asset_dict

class ModStub:
	var info: ModInfo

	func _init(mod_info: ModInfo) -> void:
		info = mod_info

	func get_represented_by(data: ModInfo) -> bool:
		return info.mod_id == data.mod_id

# Simplified PreparePool (assumed to exist elsewhere)
class PrefabPool:
	static func has_prefab(name: String) -> bool:
		# Placeholder: check if prefab already exists
		return false

	static func add_prefab(name: String, scene: PackedScene, stub = null) -> void:
		# Placeholder: add to pool
		pass

	static func remove_prefab(name: String, stub: ModStub) -> void:
		# Placeholder: remove from pool
		pass

# Simplified PrefabDatabase (assumed to exist elsewhere)
class PrefabRegistryInner:
	func add_prefab(name: String, scene: PackedScene, stub = null) -> void:
		# Placeholder: add to database
		pass

	func remove_prefab(name: String, stub: ModStub) -> void:
		# Placeholder: remove from database
		pass

# Main class
var target_database: PrefabDatabase
var networked_prefabs: bool = false

var added_scenes: Array = []  # Each element: {stub: ModStub, scene_name: String, scene: PackedScene}
var current_stub: ModStub

func _ready() -> void:
	# Initialize
	added_scenes = []
	# Load inherent prefabs from a fixed directory (e.g., res://mods/inherent_prefabs/)
	var inherent_dir = "res://mods/inherent_prefabs/"
	if DirAccess.dir_exists_absolute(inherent_dir):
		var dir = DirAccess.open(inherent_dir)
		if dir:
			dir.list_dir_begin()
			var file_name = dir.get_next()
			while file_name != "":
				if not dir.current_is_dir() and (file_name.ends_with(".tscn") or file_name.ends_with(".scn")):
					var scene_path = inherent_dir + file_name
					var scene = load(scene_path)
					if scene is PackedScene:
						var scene_name = file_name.get_basename()
						if not PrefabPool.has_prefab(scene_name):
							if networked_prefabs:
								PrefabPool.add_prefab(scene_name, scene, null)
							target_database.add_prefab(scene_name, scene, null)
				file_name = dir.get_next()
			dir.list_dir_end()

func load_prefab(scene: PackedScene, stub: ModStub) -> void:
	if scene == null:
		return
	var scene_name = scene.resource_path.get_file().get_basename()
	if networked_prefabs:
		PrefabPool.add_prefab(scene_name, scene, stub)
	target_database.add_prefab(scene_name, scene, stub)
	added_scenes.append({"stub": stub, "scene_name": scene_name, "scene": scene})

func handle_asset_bundle_mod(data: ModInfo, asset_bundle_path: String) -> void:
	# In Godot, we load scenes from a directory instead of an AssetBundle.
	# asset_bundle_path is a directory containing .tscn files.
	var key = "prefabs"
	if data.assets.has(key):
		current_stub = ModStub.new(data)
		var scene_list = data.assets[key]
		if scene_list is Array:
			for scene_name in scene_list:
				if typeof(scene_name) != TYPE_STRING:
					continue
				var scene_path = asset_bundle_path + "/" + scene_name + ".tscn"
				if ResourceLoader.exists(scene_path):
					var scene = load(scene_path)
					load_prefab(scene, current_stub)

func handle_addressable_mod(data: ModInfo, locator: String) -> void:
	# Simplified: load from a directory based on mod_id.
	var key = "prefabs"
	if data.assets.has(key):
		current_stub = ModStub.new(data)
		var scene_list = data.assets[key]
		if scene_list is Array:
			for scene_name in scene_list:
				var scene_path = "res://mods/" + data.mod_id + "/" + scene_name + ".tscn"
				if ResourceLoader.exists(scene_path):
					var scene = load(scene_path)
					load_prefab(scene, current_stub)

func unload_assets(data: ModInfo) -> void:
	for i in range(added_scenes.size() - 1, -1, -1):
		var entry = added_scenes[i]
		if entry.stub.get_represented_by(data):
			var scene_name = entry.scene_name
			if networked_prefabs:
				PrefabPool.remove_prefab(scene_name, entry.stub)
			target_database.remove_prefab(scene_name, entry.stub)
			added_scenes.remove_at(i)
