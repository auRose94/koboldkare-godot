@tool
extends EditorScript
## A Godot editor tool to find a node by its network ID.
## Replaces the Unity PhotonViewFinder script, using Godot's built-in networking concepts.
## It searches the current scene for nodes that have a "network_id" metadata set.

var find_id: int = 0

func _run() -> void:
	# Get the root of the currently edited scene
	var root = get_scene()
	if root == null:
		print("No scene open in editor.")
		return
	
	# Recursively search for a node with matching metadata
	var found = _find_node_by_network_id(root, find_id)
	if found:
		print("Found node: ", found.get_path())
		# Optionally select it in the editor
		EditorInterface.get_selection().clear()
		EditorInterface.get_selection().add_node(found)
	else:
		print("Couldn't find node with network_id = ", find_id)

func _find_node_by_network_id(node: Node, id: int) -> Node:
	# Check current node
	if node.has_meta("network_id") and int(node.get_meta("network_id")) == id:
		return node
	# Recurse into children
	for child in node.get_children():
		var result = _find_node_by_network_id(child, id)
		if result:
			return result
	return null