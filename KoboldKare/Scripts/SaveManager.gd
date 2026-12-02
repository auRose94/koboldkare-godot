extends Node
class_name SaveManager

# SaveManager — ported from Unity SaveManager.cs to Godot 4.
# Collects save data from every ISavable node in the scene, writes JSON to
# user://saves/, captures a screenshot thumbnail, and restores on load.

static var instance: SaveManager = null

const SAVE_DIR: String = "user://saves"
const SAVE_EXTENSION: String = ".sav"
const IMAGE_EXTENSION: String = ".jpg"
const SAVE_HEADER: String = "KKSAVE"
const SAVE_VERSION: String = "KoboldKare-1.0"

var save_datas: Array = []  # Array[SaveData]
var last_error: String = ""
var loading: bool = false


func _ready() -> void:
	instance = self
	init()


# ----- C# Init(): ensure dir, enumerate saves -----
func init() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	save_datas.clear()
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(SAVE_EXTENSION):
			var path := SAVE_DIR + "/" + file_name
			var time := FileAccess.get_modified_time(path)
			save_datas.append(SaveData.new(path, int(time)))
		file_name = dir.get_next()
	dir.list_dir_end()
	save_datas.sort_custom(func(a: SaveData, b: SaveData) -> bool:
		return a.modified_time > b.modified_time)


# C# GetSaveDatas() — return a copy.
func get_save_datas() -> Array:
	return save_datas.duplicate()

# C# create a fresh (unsaved) SaveData for a new game.
func create_default_save() -> SaveData:
	var unix := Time.get_unix_time_from_system()
	var path := "%s/save_%d%s" % [SAVE_DIR, int(unix), SAVE_EXTENSION]
	return SaveData.new(path, int(unix))


# ----- C# IsLoadable -----
func is_loadable(filename: String) -> bool:
	last_error = ""
	if not FileAccess.file_exists(filename):
		last_error = "File does not exist: " + filename
		return false
	var data := _read_json(filename)
	if data.is_empty():
		last_error = "Not a json file: " + filename
		return false
	if str(data.get("header", "")) != SAVE_HEADER:
		last_error = "Not a save file: " + filename
		return false
	var version := str(data.get("version", ""))
	if version != SAVE_VERSION:
		push_warning("SaveManager: loading a save from a different version (%s)." % version)
	return true


# ----- C# Save(filename, action) -----
# C# signature: Save(string filename, SaveCompleteAction action = null).
func save(filename: String = "", action: Callable = Callable()) -> void:
	if filename == "":
		filename = "save_%d" % int(Time.get_unix_time_from_system())
	if filename.ends_with(SAVE_EXTENSION):
		filename = filename.substr(0, filename.length() - SAVE_EXTENSION.length())
	elif filename.ends_with(IMAGE_EXTENSION):
		filename = filename.substr(0, filename.length() - IMAGE_EXTENSION.length())
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var save_path := "%s/%s%s" % [SAVE_DIR, filename, SAVE_EXTENSION]

	var root := {}
	root["header"] = SAVE_HEADER
	root["version"] = SAVE_VERSION
	var tree := get_tree()
	var scene: Node = tree.current_scene if tree != null and tree.current_scene != null else (tree.root if tree != null else null)
	root["mapName"] = scene.scene_file_path.get_file().get_basename() if scene != null and scene.scene_file_path != "" else "MainMap"
	root["mapKey"] = _find_map_key(root["mapName"])
	root["modList"] = _collect_mod_list()
	root["objects"] = _collect_objects(scene)

	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		last_error = "Cannot write save file: " + save_path
		push_error(last_error)
		return
	file.store_string(JSON.stringify(root, "\t"))
	file.close()

	# Save a screenshot thumbnail (C# Screenshotter).
	var image_path := "%s/%s%s" % [SAVE_DIR, filename, IMAGE_EXTENSION]
	_save_screenshot(image_path)

	var slot := SaveData.new(save_path, int(FileAccess.get_modified_time(save_path)))
	if not save_datas.has(slot):
		save_datas.append(slot)
	save_datas.sort_custom(func(a: SaveData, b: SaveData) -> bool:
		return a.modified_time > b.modified_time)
	if action.is_valid():
		action.call()


# ----- C# Save(filename, action) via a slot -----
func save_game(slot: SaveData, action: Callable = Callable()) -> void:
	if slot == null:
		return
	save(slot.path.get_file().get_basename(), action)


# ----- C# RemoveSave -----
func remove_save(filename: String) -> bool:
	var image_save_path := filename.substr(0, filename.length() - SAVE_EXTENSION.length()) + IMAGE_EXTENSION
	if not FileAccess.file_exists(filename):
		last_error = "Indicated save file doesn't exist! (" + filename + ")"
		push_warning(last_error)
		return false
	DirAccess.remove_absolute(filename)
	if FileAccess.file_exists(image_save_path):
		DirAccess.remove_absolute(image_save_path)
	for i in range(save_datas.size() - 1, -1, -1):
		if save_datas[i].path == filename:
			save_datas.remove_at(i)
	return true

func delete_save(slot: SaveData) -> void:
	if slot != null and slot.path != "":
		remove_save(slot.path)


# ----- C# Load(filename) -----
func load(filename: String) -> void:
	_load_save(filename)

func load_game(slot: SaveData) -> void:
	if slot != null:
		load(slot.path)


func _load_save(filename: String) -> void:
	if not is_loadable(filename):
		push_error("SaveManager: failed to load: " + last_error)
		return
	loading = true
	var data := _read_json(filename)
	var map_name := str(data.get("mapName", "MainMap"))
	var map_key := str(data.get("mapKey", ""))
	var mod_list: Array = data.get("modList", [])

	# C# MakeSureMapIsLoadedThenLoadSave: set mods + selected map.
	_apply_mod_list(mod_list)
	_select_map(map_name, map_key)

	# Restore objects.
	var tree := get_tree()
	var scene: Node = tree.current_scene if tree != null and tree.current_scene != null else (tree.root if tree != null else null)
	if scene != null:
		var objects: Array = data.get("objects", [])
		for obj in objects:
			if obj is Dictionary and obj.has("path"):
				var node := scene.get_node_or_null(NodePath(obj["path"]))
				if node != null and node.has_method("load"):
					node.load(obj.get("data", {}))
	loading = false


# ----- Collection helpers -----
func _collect_objects(scene: Node) -> Array:
	var objects: Array = []
	if scene == null:
		return objects
	var savables := _find_savables(scene)
	for savable in savables:
		var node_dict := {}
		if savable.has_method("save"):
			savable.save(node_dict)
		objects.append({
			"path": scene.get_path_to(savable),
			"data": node_dict,
		})
	return objects


func _find_savables(node: Node) -> Array:
	var result: Array = []
	if node.has_method("save") and node.has_method("load"):
		result.append(node)
	for child in node.get_children():
		if child is Node:
			result.append_array(_find_savables(child))
	return result


func _collect_mod_list() -> Array:
	var mods: Array = []
	var mm: Node = ModManager.get_instance()
	if mm == null or not mm.has_method("get_full_mod_list"):
		return mods
	for mod in mm.get_full_mod_list():
		if mod == null:
			continue
		var entry := {}
		if mod is Dictionary:
			entry = mod.duplicate()
		elif "title" in mod:
			entry["title"] = str(mod.title)
		if entry.is_empty():
			continue
		mods.append(entry)
	return mods


func _apply_mod_list(mod_list: Array) -> void:
	if mod_list.is_empty():
		return
	var mm: Node = ModManager.get_instance()
	if mm == null or not mm.has_method("set_loaded_mods"):
		push_warning("SaveManager: ModManager.set_loaded_mods unavailable; skipping mods.")
		return
	var stubs: Array = []
	for entry in mod_list:
		if entry is Dictionary:
			stubs.append(entry)
	mm.set_loaded_mods(stubs)


func _select_map(map_name: String, map_key: String) -> void:
	var nm: Node = NetworkManager.get_instance()
	if nm != null and nm.has_method("set_selected_map") and map_key != "":
		nm.set_selected_map(map_key)
	elif map_name != "":
		PlayableMapDatabase.try_get_playable_map(map_name)


func _find_map_key(map_name: String) -> String:
	for map in PlayableMapDatabase.get_playable_maps():
		if map == null:
			continue
		if map.get_scene_name() == map_name:
			for key in map.keys:
				return key
	return ""


func _save_screenshot(image_path: String) -> void:
	var screenshotter: Node = get_node_or_null("/root/Screenshotter")
	if screenshotter == null:
		var tree := get_tree()
		if tree != null:
			screenshotter = tree.root.get_node_or_null("Screenshotter")
	if screenshotter == null or not screenshotter.has_method("take_screenshot"):
		return
	var image: Image = screenshotter.take_screenshot()
	if image == null:
		return
	image.save_jpg(image_path, 0.8)


# ----- Helpers -----
func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}
