# DragonMailObjective.gd
# Ported from Unity C# DragonMailObjective.cs to Godot 4 GDScript.
# Simplified for single-player: removed Photon networking, uses Godot signals and Dictionary for JSON.

extends Node
class_name DragonMailObjective

# Signal emitted when the objective is completed
signal completed
# Signal emitted when the objective is updated
signal updated

# Whether the objective should auto-advance when conditions are met
var auto_advance: bool = false

# Title of the objective (localized string replaced with plain string)
var title: String = ""

# Returns the localized title (simple string for now)
func get_title() -> String:
	return title

# Triggers the completed signal after updating
func trigger_complete() -> void:
	trigger_update()
	completed.emit()

# Triggers the updated signal
func trigger_update() -> void:
	updated.emit()

# Called to advance the objective (e.g., move to a position)
func advance(position: Vector3) -> void:
	pass

# Called when the objective is registered (e.g., added to a quest log)
func register() -> void:
	pass

# Called when the objective is unregistered
func unregister() -> void:
	pass

# Returns the body text of the objective
func get_text_body() -> String:
	return ""

# Save objective data to a dictionary (replaces JSONNode)
func save(node: Dictionary) -> void:
	pass

# Load objective data from a dictionary
func load(node: Dictionary) -> void:
	pass

# Called in editor when values change (Unity's OnValidate)
func on_validate() -> void:
	pass

# --- Shared helpers (mirror C# GetComponent/GetComponentInParent/transform.position) ---

# Find the first Kobold on this node or among its descendants.
static func find_kobold(obj) -> Node:
	if obj == null:
		return null
	if obj is Kobold:
		return obj
	for child in obj.get_children():
		var found = find_kobold(child)
		if found != null:
			return found
	return null

# Walk up the ancestors to find a Kobold (C# GetComponentInParent).
static func find_kobold_in_parent(obj) -> Node:
	var node: Node = obj
	while node != null:
		if node is Kobold:
			return node
		node = node.get_parent()
	return null

# Node world position with a safe null fallback.
static func node_position(obj) -> Vector3:
	return obj.global_position if obj != null else Vector3.ZERO
