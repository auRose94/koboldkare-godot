class_name UsableMachine
extends GenericUsable

## Base class for usable machines that can be constructed/deconstructed.
## Handles construction state, saving/loading, and multiplayer synchronization.
##
## C# hierarchy: UsableMachine : GenericUsable (GenericUsable : MonoBehaviourPun,
## ISavable). This port keeps that inheritance so Kobold._try_interact_with_nearby_usable
## (which does `if node is GenericUsable`) actually reaches machines.

@export var constructed: bool = false
@export var tracked_constructed_objects: Array[NodePath] = []

var _tracked_nodes: Array[Node] = []

func _ready() -> void:
	# Resolve tracked node paths
	_tracked_nodes.clear()
	for path in tracked_constructed_objects:
		var node := get_node_or_null(path)
		if node:
			_tracked_nodes.append(node)
		else:
			push_warning("UsableMachine: Could not find node at path: " + str(path))
	
	# Initialize construction state
	set_constructed(constructed)


## Set the constructed state and update all tracked objects.
## If not the server, requests the change via RPC.
func set_constructed(is_constructed: bool) -> void:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		# Request the server to change the state
		set_constructed_rpc.rpc_id(1, is_constructed)
	else:
		set_constructed_rpc(is_constructed)


## RPC to actually apply the construction state locally.
@rpc("any_peer", "call_local", "reliable")
func set_constructed_rpc(is_constructed: bool) -> void:
	constructed = is_constructed
	for node in _tracked_nodes:
		if node:
			node.visible = is_constructed


## Save the machine's state into the given dictionary.
## C#: Save(JSONNode node) -> base.Save(node); node["constructed"] = constructed;
## Matches the GenericUsable.save(data: Dictionary) contract used by SaveManager.
func save(data: Dictionary) -> void:
	super.save(data)
	data["constructed"] = constructed


## Load the machine's state from a dictionary.
## C#: Load(JSONNode node) -> if (node.HasKey("constructed")) SetConstructed(node["constructed"]);
## Matches the GenericUsable.load(data: Dictionary) contract used by SaveManager.
func load(data: Dictionary) -> void:
	super.load(data)
	if data.has("constructed"):
		set_constructed(data["constructed"])