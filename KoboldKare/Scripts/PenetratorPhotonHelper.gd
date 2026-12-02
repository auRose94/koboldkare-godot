extends Node
# PenetratorPhotonHelper
# Replaces Photon with Godot's high-level MultiplayerAPI.
# Listens to the Penetrator's penetration_started signal and notifies
# other clients to perform the same penetration via reliable RPC.

@export var penetrator_path: NodePath
@onready var penetrator: Node = get_node(penetrator_path) if penetrator_path else null

func _ready():
	if penetrator == null:
		push_error("Penetrator not found")
		return
	if penetrator.has_signal("penetration_started"):
		penetrator.connect("penetration_started", Callable(self, "_on_penetration_started"))
	else:
		push_error("Penetrator does not have penetration_started signal")

func _exit_tree():
	if penetrator and penetrator.has_signal("penetration_started"):
		penetrator.disconnect("penetration_started", Callable(self, "_on_penetration_started"))

func _on_penetration_started(penetrable: Node):
	# Only the local authority should send the RPC
	if not is_multiplayer_authority():
		return
	# Find the node that contains the penetrable (the "other" object)
	var other_node = penetrable.get_parent()
	if other_node == null:
		return
	# Get all Penetrable nodes under other_node
	var penetrables = _get_penetrables(other_node)
	var index = penetrables.find(penetrable)
	if index == -1:
		return
	# Send RPC to all other peers (not to self)
	rpc("_penetrate_rpc", other_node.get_path(), index)

@rpc("any_peer", "call_remote", "reliable")
func _penetrate_rpc(other_path: NodePath, penetrable_index: int):
	var other_node = get_node_or_null(other_path)
	if other_node == null:
		return
	var penetrables = _get_penetrables(other_node)
	if penetrable_index < 0 or penetrable_index >= penetrables.size():
		return
	var penetrable = penetrables[penetrable_index]
	# Avoid duplicate penetration if already penetrating something else
	if penetrator.has_method("is_penetrating") and penetrator.is_penetrating():
		return
	if penetrator.has_method("penetrate"):
		penetrator.call("penetrate", penetrable)
	else:
		push_error("Penetrator does not have penetrate method")

func _get_penetrables(node: Node) -> Array:
	var result = []
	_collect_penetrables(node, result)
	return result

func _collect_penetrables(node: Node, result: Array):
	for child in node.get_children():
		if child is Penetrable:  # Assumes a Penetrable class exists
			result.append(child)
		_collect_penetrables(child, result)