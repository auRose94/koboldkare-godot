extends Node3D
class_name SoilTile
## SoilTile - A farm tile that can have debris and a planted plant.
## Multiplayer: uses Godot's high-level MultiplayerAPI. The host is authoritative.
## Modding: plant prefab is loaded from a resource path (PackedScene).

signal tile_cleared(tile: SoilTile)

# Static listener list (C# `public static event TileClearedAction tileCleared;`)
static var _tile_cleared_listeners: Array[Callable] = []

static func add_tile_cleared_listener(action: Callable) -> void:
	if action not in _tile_cleared_listeners:
		_tile_cleared_listeners.append(action)

static func remove_tile_cleared_listener(action: Callable) -> void:
	_tile_cleared_listeners.erase(action)

@export var has_debris: bool = false
@export var debris: Array[Node3D] = []
@export var plant_prefab: PackedScene

var planted: Node3D = null

func _ready() -> void:
	set_debris(has_debris)

func get_plantable() -> bool:
	return (planted == null or planted.get("possible_next_generations") == null or planted.possible_next_generations.size() == 0) and not has_debris

func get_plant_position() -> Vector3:
	return global_position + Vector3.UP * 0.35

func set_debris(new_has_debris: bool) -> void:
	has_debris = new_has_debris
	for obj in debris:
		obj.visible = has_debris
	if not has_debris:
		tile_cleared.emit(self)
		for cb in _tile_cleared_listeners.duplicate():
			cb.call(self)

func get_debris() -> bool:
	return has_debris

# RPC to set debris from network
@rpc("authority", "call_remote", "reliable")
func rpc_set_debris(new_has_debris: bool) -> void:
	set_debris(new_has_debris)

# RPC to request planting (called by any peer, executed on server)
@rpc("any_peer", "call_local", "reliable")
func plant_rpc(seed: int, spawn_data: PackedByteArray) -> void:
	if not multiplayer.is_server():
		return
	# Destroy the seed item if it exists (optional)
	# (Original code destroyed the seed view; we skip that)
	
	# Instantiate the plant prefab on the server
	if plant_prefab == null:
		push_error("SoilTile: plant_prefab not assigned")
		return
	var plant_instance: Node3D = plant_prefab.instantiate()
	plant_instance.position = get_plant_position()
	# Add to the scene tree (parent of the tile)
	get_parent().add_child(plant_instance)
	# Apply spawn data to the plant if it has a method
	if plant_instance.has_method("set_spawn_data"):
		plant_instance.set_spawn_data(spawn_data)
	# Set the planted reference on all peers
	var path = plant_instance.get_path()
	rpc("rpc_set_planted", path)

@rpc("authority", "call_remote", "reliable")
func rpc_set_planted(planted_path: NodePath) -> void:
	if planted_path == NodePath(""):
		planted = null
		return
	var node = get_node_or_null(planted_path)
	if node == null:
		push_warning("SoilTile: Planted node not found at path: %s" % planted_path)
		return
	# Optionally, if the node is a plant, assign it
	planted = node

func save() -> Dictionary:
	var data := {
		"has_debris": has_debris,
		"planted_path": planted.get_path() if planted else ""
	}
	return data

func load(data: Dictionary) -> void:
	set_debris(data.get("has_debris", false))
	var path_str: String = data.get("planted_path", "")
	if path_str == "":
		planted = null
	else:
		var path = NodePath(path_str)
		var node = get_node_or_null(path)
		planted = node