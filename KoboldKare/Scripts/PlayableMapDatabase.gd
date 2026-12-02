class_name PlayableMapDatabase
extends Node

# Inner class representing a playable map
class MapEntry:
	var scene_name: String
	var scene_path: String
	var keys: Array[String] = []
	
	func _init(p_scene_name: String, p_scene_path: String, p_keys: Array[String] = []) -> void:
		scene_name = p_scene_name
		scene_path = p_scene_path
		keys = p_keys
	
	func get_scene_name() -> String:
		return scene_name
	
	func get_represented_by_key(key: String) -> bool:
		return key == scene_name or key in keys
	
	func load_async() -> PackedScene:
		return load(scene_path) as PackedScene

# Static instance
static var instance: PlayableMapDatabase

# Instance variables
var playable_maps: Array = []

func _ready() -> void:
	if instance != null:
		queue_free()
		return
	instance = self
	_scan_mods()
	# Connect to map request signal (if using a signal, otherwise static call)
	# For simplicity, we use static method request_map() instead of an event

# Scan mods/ folder for .pck and .scn files to add as playable maps
func _scan_mods() -> void:
	var mods_dir = "res://mods/"
	if not DirAccess.dir_exists_absolute(mods_dir):
		return
	var dir = DirAccess.open(mods_dir)
	if dir == null:
		push_error("Failed to open mods directory: " + mods_dir)
		return
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir():
			var file_path = mods_dir + file_name
			if file_name.ends_with(".pck"):
				# Load resource pack
				var success = ProjectSettings.load_resource_pack(file_path)
				if success:
					print("Loaded resource pack: " + file_path)
				else:
					push_error("Failed to load resource pack: " + file_path)
			elif file_name.ends_with(".scn"):
				# Load scene as a playable map
				var packed_scene = load(file_path) as PackedScene
				if packed_scene:
					var map_name = file_name.get_basename()
					var map = MapEntry.new(map_name, file_path)
					add_playable_map(map)
					print("Added playable map from mod: " + file_path)
		file_name = dir.get_next()
	dir.list_dir_end()

# Static methods for managing the database
static func add_playable_map(map) -> void:
	if instance == null:
		push_error("PlayableMapDatabase instance not ready")
		return
	instance.playable_maps.append(map)
	instance.playable_maps.sort_custom(func(a, b): return a.get_scene_name() < b.get_scene_name())

static func remove_playable_map(map) -> void:
	if instance == null:
		return
	instance.playable_maps.erase(map)
	instance.playable_maps.sort_custom(func(a, b): return a.get_scene_name() < b.get_scene_name())

static func get_playable_maps() -> Array:
	if instance == null:
		return []
	return instance.playable_maps.duplicate()

static func try_get_playable_map(key: String):
	if instance == null:
		return null
	for map in instance.playable_maps:
		if map.get_represented_by_key(key):
			return map
	return null

# Static method to request a map by name (replaces the event)
static func request_map(map_name: String) -> PackedScene:
	if map_name == "MainMenu" or map_name == "ErrorScene":
		# Built-in entry scenes live at the project root in the port.
		var scene_path = "res://" + map_name + ".tscn"
		return load(scene_path) as PackedScene
	var map = try_get_playable_map(map_name)
	if map:
		return map.load_async()
	push_error("Could not find map: " + map_name)
	# Fallback to error scene
	return load("res://scenes/ErrorScene.tscn") as PackedScene
