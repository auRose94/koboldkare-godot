# PhotonEditorUtils.gd
# Godot 4 port of Unity's PhotonEditorUtils (simplified, single-player)
# Provides editor utility functions for project settings and path handling.
# Network/Photon-specific parts are omitted.

class_name PhotonEditorUtils
extends RefCounted

# Adds a scripting define symbol to all build target groups.
# In Godot, this adds a custom project setting under "editor/define_symbols".
static func add_scripting_define_symbol(define_symbol: String) -> void:
	var current: Array = ProjectSettings.get_setting("editor/define_symbols", [])
	if not current.has(define_symbol):
		current.append(define_symbol)
		ProjectSettings.set_setting("editor/define_symbols", current)
		ProjectSettings.save()

# Removes PUN-related define symbols (no-op in single-player Godot).
static func clean_up_pun_defines() -> void:
	# In a single-player project, no PUN defines exist.
	pass

# Gets the parent directory of a path, optionally searching for a specific parent name.
static func get_parent_directory(path: String, parent_name: String = "") -> String:
	var dir := DirAccess.open(path)
	if dir == null:
		return ""
	var parent_path := dir.get_current_dir()
	if parent_name.is_empty():
		return parent_path
	var parent_dir := DirAccess.open(parent_path.get_base_dir())
	if parent_dir == null:
		return ""
	if parent_dir.get_current_dir().get_file() == parent_name:
		return parent_dir.get_current_dir()
	# Recursive search upward
	return get_parent_directory(parent_dir.get_current_dir(), parent_name)

# Checks if a Node is part of an instanced scene (prefab equivalent).
static func is_prefab(node: Node) -> bool:
	# In Godot, an instanced scene has an owner set and is not the scene root.
	return node.owner != null and node != node.owner

# Creates a foldout toggle (editor GUI helper).
static func foldout(is_expanded: bool, label: String) -> bool:
	# Simplified: toggles state and prints label.
	# In a real editor tool, you'd use EditorVBox and Button.
	print(label)
	return not is_expanded