## Ported Unity->Godot stub for ModManager.
## Stub: compiles clean; behavior TODO.

class_name ModManager
extends Node

enum ModStatus { INITIALIZING, SCANNING_FOR_MODS, LOADING_MODS, READY, FAILED }
enum ModSource { LOCAL_MOD_FOLDER, ANY }

signal mod_list_changed
signal finished_loading
signal ready_changed

class ModInfoData:
	var title: String = ""
	var directory_path: String = ""
	var version: String = "v0.0.1"
	var assets: Dictionary = {}
	var description: String = ""
	var load_priority: float = 0.0
	var source: int = ModSource.LOCAL_MOD_FOLDER

class ModStub:
	var enabled: bool = false
	var caused_exception: bool = false
	var title: String = ""
	var folder_title: String = ""
	var description: String = ""
	var source: int = ModSource.LOCAL_MOD_FOLDER
	var load_priority: float = 0.0

	func _init(data = null, extra: String = "") -> void:
		if data is ModInfoData:
			title = data.title
			folder_title = data.directory_path.get_file()
			description = data.description
			source = data.source
			load_priority = data.load_priority
			enabled = true
		elif data != null:
			title = str(data)
			folder_title = str(extra)

	func to_dict() -> Dictionary:
		return {
			"enabled": enabled,
			"folder_title": folder_title,
			"title": title,
			"description": description,
			"source": source,
			"load_priority": load_priority,
		}

class Mod:
	var info: ModInfoData
	var enabled: bool = false
	var caused_exception: bool = false
	var _loaded: bool = false

	func _init(p_info: ModInfoData) -> void:
		info = p_info

	func is_valid() -> bool:
		return true

	func get_assets_loaded() -> bool:
		return _loaded

	func load_resources() -> bool:
		_loaded = true
		return true

	func set_assets_available(active: bool) -> bool:
		_loaded = active
		return true

static var _instance: Node = null
static var instance: Node = null

var status: int = ModStatus.INITIALIZING
var mods_ready: bool = false
var failed_to_load_mods: bool = false

func _ready() -> void:
	_instance = self
	instance = self
	mods_ready = true
	status = ModStatus.READY
	finished_loading.emit()

static func get_instance() -> Node:
	return _instance

static func get_ready() -> bool:
	return _instance != null and _instance.mods_ready

static func is_ready() -> bool:
	return get_ready()

static func get_status() -> int:
	return _instance.status if _instance != null else ModStatus.INITIALIZING

static func get_failed_to_load_mods() -> bool:
	return _instance != null and _instance.failed_to_load_mods

static func get_full_mod_list() -> Array:
	return []

static func get_player_config() -> Array:
	return []

static func set_mod_enabled(stub: RefCounted, active: bool) -> void:
	pass

static func all_mods_set_active(active: bool) -> void:
	pass

static func all_mods_set_active_static(active: bool) -> void:
	pass

static func AllModsSetActive(active: bool) -> void:
	pass

static func save_config() -> void:
	pass

static func add_mod(mod_path: String) -> void:
	pass

static func remove_mod(mod_path: String) -> void:
	pass

static func try_get_last_exception() -> String:
	return ""
