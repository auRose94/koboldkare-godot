extends RefCounted
class_name StringTablePostProcessor

# A simple port of Unity's StringTablePostProcessor for Godot 4.
# This class handles loading string tables and shared table data from mods.
# Since Godot doesn't have Addressables or AssetBundles, we use a simplified approach.

var added_string_tables: Array = []
var added_shared_table_data: Array = []
var current_stub: String = ""

func _init():
	# Initialize any providers here if needed
	pass

func handle_asset_bundle_mod(mod_data, asset_bundle):
	# Load string tables and shared table data from the given asset bundle directory.
	var dir = DirAccess.open(asset_bundle)
	if not dir:
		print("Could not open asset bundle: ", asset_bundle)
		return
	# Handle StringTables
	if dir.dir_exists("StringTables"):
		dir.change_dir("StringTables")
		while true:
			var file = dir.get_next()
			if file == "":
				break
			# Load only .tres or .tscn files as resources
			if file.ends_with(".tres") or file.ends_with(".tscn"):
				var res = load(asset_bundle + "/StringTables/" + file)
				if res and res is StringTable:
					current_stub = mod_data
					load_string_table(res)
		# Return to root directory
		dir.change_dir("..")
	# Handle SharedStringData
	if dir.dir_exists("SharedStringData"):
		dir.change_dir("SharedStringData")
		while true:
			var file = dir.get_next()
			if file == "":
				break
			# Assume primary key is the filename without extension
			if file.ends_with(".tres") or file.ends_with(".tscn"):
				var res = load(asset_bundle + "/SharedStringData/" + file)
				if res and res is SharedTableData:
					var primary_key = file.rsplit(".", true)[0]
					current_stub = mod_data
					load_shared_table_data(primary_key, res)
	# Return to root directory
		dir.change_dir("..")

func load_string_table(table):
	if table == null:
		return
	added_string_tables.append({
		"stub": current_stub,
		"table": table,
		"primary_key": table.name
	})

func load_shared_table_data(primary_key: String, table):
	if table == null:
		return
	added_shared_table_data.append({
		"stub": current_stub,
		"table": table,
		"primary_key": primary_key
	})

# Example method to process a mod's data
func process_mod(mod_data):
	# This would be called when a mod is loaded
	# For now, just print
	print("Processing mod: ", mod_data)
