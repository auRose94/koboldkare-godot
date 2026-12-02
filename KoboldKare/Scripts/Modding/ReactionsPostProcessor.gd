extends Node
# ReactionsPostProcessor.gd
# Ported from Unity C# script to Godot 4 GDScript.
# Simplified for single-player Godot: no Addressables, no AssetBundles.

# Inner class to hold a reaction and its associated mod stub.
class ModStubReactionPair:
	var stub
	var obj

# Inner class to hold a stub and an addressable handle (simplified to a resource).
class ModStubAddressableHandlePair:
	var stub
	var handle

# List of added reactions.
var added_reactions: Array = []
# List of addressable handles (simplified to loaded resources).
var op_handles: Array = []

# Current mod stub being processed.
var current_stub

# Label used to find reactions in mods (simplified to a string).
var search_label: String = "reactions"

func _ready():
	# Equivalent to base.Awake() in Unity.
	# In Godot, we call super._ready() if we had a base class.
	# Here we just initialize.
	added_reactions = []
	op_handles = []
	# Load inherent assets (all reactions from a default directory).
	load_inherent_assets()

# Load all inherent reactions from a default directory.
func load_inherent_assets():
	var dir_path = "res://data/reactions/"
	if DirAccess.dir_exists_absolute(dir_path):
		var dir = DirAccess.open(dir_path)
		if dir:
			dir.list_dir_begin()
			var file_name = dir.get_next()
			while file_name != "":
				if not dir.current_is_dir() and file_name.ends_with(".tres"):
					var reaction = load(dir_path + "/" + file_name)
					if reaction is ScriptableReagentReaction:
						load_reaction_inherent(reaction)
				file_name = dir.get_next()
			dir.list_dir_end()

# Handle a mod that uses addressables (simplified: load from a directory).
func handle_addressable_mod(data, locator):
	# In Godot, we don't have Addressables. We'll treat locator as a directory path.
	# The original used locator.Locate to find assets. We'll just load all .tres files from locator.
	if locator is String and DirAccess.dir_exists_absolute(locator):
		current_stub = ModManager.ModStub.new(data)
		var dir = DirAccess.open(locator)
		if dir:
			dir.list_dir_begin()
			var file_name = dir.get_next()
			while file_name != "":
				if not dir.current_is_dir() and file_name.ends_with(".tres"):
					var reaction = load(locator + "/" + file_name)
					if reaction is ScriptableReagentReaction:
						load_reaction(reaction)
				file_name = dir.get_next()
			dir.list_dir_end()

# Handle a mod from an asset bundle (simplified: load from a directory).
func handle_asset_bundle_mod(data, asset_bundle):
	# In Godot, we don't have AssetBundles. We'll treat asset_bundle as a directory path.
	var key = search_label
	var root_node = data.assets  # This is expected to be a Dictionary.
	if root_node.has(key):
		current_stub = ModManager.ModStub.new(data)
		var array = root_node[key]
		if array is Array:
			for asset_name in array:
				if typeof(asset_name) != TYPE_STRING:
					continue
				var reaction = load(asset_bundle + "/" + asset_name)
				if reaction is ScriptableReagentReaction:
					load_reaction(reaction)

# Load an inherent reaction (no mod stub).
func load_reaction_inherent(reaction):
	ReactionsDatabase.add_asset(reaction, null)

# Load a reaction from a mod.
func load_reaction(reaction):
	if reaction == null:
		return
	var pair = ModStubReactionPair.new()
	pair.stub = current_stub
	pair.obj = reaction
	added_reactions.append(pair)
	ReactionsDatabase.add_asset(reaction, current_stub)

# Unload all assets belonging to a specific mod.
func unload_assets(data):
	var i = 0
	while i < added_reactions.size():
		if added_reactions[i].stub.get_represented_by(data):
			ReactionsDatabase.remove_asset(added_reactions[i].obj, added_reactions[i].stub)
			added_reactions.remove_at(i)
			i -= 1
		i += 1

	i = 0
	while i < op_handles.size():
		if op_handles[i].stub.get_represented_by(data):
			# Release the resource if needed (Godot auto-manages resources, but we can free if necessary).
			op_handles.remove_at(i)
			i -= 1
		i += 1

	# Call base unload if we had a base class.
	# super.unload_assets(data)
