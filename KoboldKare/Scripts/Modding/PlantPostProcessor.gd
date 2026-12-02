extends ModPostProcessor
class_name PlantPostProcessor

# Data structures to track added plants and their mod stubs
class ModStubPlantPair:
	var stub
	var plant
	func _init(p_stub = null, p_plant = null) -> void:
		stub = p_stub
		plant = p_plant

class ModStubAddressableHandlePair:
	var stub
	var handle
	func _init(p_stub = null, p_handle = null) -> void:
		stub = p_stub
		handle = p_handle

var added_plants: Array = []
var op_handles: Array = []
var current_stub

func _ready():
	# Call base class _ready if needed
	super._ready()
	added_plants = []
	op_handles = []
	# Load inherent plants from a predefined directory
	_load_inherent_plants()

func _load_inherent_plants():
	# Load all .tres files from the inherent plants directory
	var dir = DirAccess.open("res://plants/inherent")
	if dir == null:
		push_warning("Inherent plants directory not found: res://plants/inherent")
		return
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var plant = load("res://plants/inherent/" + file_name)
			if plant:
				_add_plant(plant, null)
		file_name = dir.get_next()
	dir.list_dir_end()

func handle_addressable_mod(data, locator):
	# In Godot, we treat locator as a list of resource paths or a dictionary
	# For simplicity, we extract plant paths from the locator
	var paths = _get_plant_paths_from_locator(locator)
	_handle_mod(data, paths)

func handle_asset_bundle_mod(data, asset_bundle):
	# asset_bundle could be a directory or a pack; we extract plant paths
	var paths = _get_plant_paths_from_bundle(asset_bundle)
	_handle_mod(data, paths)

func _handle_mod(data, paths):
	current_stub = ModManager.ModStub.new(data)
	for path in paths:
		var plant = load(path)
		if plant:
			_add_plant(plant, current_stub)
	# Store the stub and paths for later unloading
	op_handles.append(ModStubAddressableHandlePair.new(current_stub, paths))

func _add_plant(plant, stub):
	if plant == null:
		return
	added_plants.append(ModStubPlantPair.new(stub, plant))
	PlantDatabase.add_asset(plant, stub)

func unload_assets() -> void:
	var data = null
	# Remove plants belonging to this mod
	var i = 0
	while i < added_plants.size():
		if added_plants[i].stub != null and added_plants[i].stub.get_represented_by(data):
			PlantDatabase.remove_asset(added_plants[i].plant, added_plants[i].stub)
			added_plants.remove_at(i)
		else:
			i += 1

	# Remove handles and release resources if needed
	i = 0
	while i < op_handles.size():
		if op_handles[i].stub != null and op_handles[i].stub.get_represented_by(data):
			# Optionally release resources here (e.g., ResourceLoader.unload)
			op_handles.remove_at(i)
		else:
			i += 1

	# Call base class unload if needed
	super.unload_assets()

# Helper functions to extract plant paths from mod data
func _get_plant_paths_from_locator(locator) -> Array:
	# In Godot, locator could be a dictionary or an array of paths
	# For this port, we assume locator is an array of strings (paths)
	if locator is Array:
		return locator
	elif locator is Dictionary and locator.has("paths"):
		return locator["paths"]
	else:
		push_warning("Unsupported locator format")
		return []

func _get_plant_paths_from_bundle(asset_bundle) -> Array:
	# asset_bundle could be a directory path or a resource pack
	# For simplicity, we assume it's a directory path and scan for .tres files
	var paths = []
	if asset_bundle is String:
		var dir = DirAccess.open(asset_bundle)
		if dir:
			dir.list_dir_begin()
			var file_name = dir.get_next()
			while file_name != "":
				if not dir.current_is_dir() and file_name.ends_with(".tres"):
					paths.append(asset_bundle + "/" + file_name)
				file_name = dir.get_next()
			dir.list_dir_end()
	return paths
