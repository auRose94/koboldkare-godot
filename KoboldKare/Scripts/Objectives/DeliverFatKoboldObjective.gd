extends Node3D
class_name DeliverFatKoboldObjective

## Objective that tracks how many fat kobolds (fatSize >= 5) are sold.
## Replaces the original Photon-based networking with Godot's High-Level MultiplayerAPI.
## Host is authoritative; clients sync via MultiplayerSynchronizer.

signal objective_updated
signal objective_completed

# Exports (serialized in editor)
@export var description: String = ""
@export var title: String = "Deliver Fat Kobolds"
@export var max_kobolds: int = 5
@export var space_beam_target_path: NodePath

# Internal state
var kobold_count: int = 0
var space_beam_target: Node3D

# Reference to a MultiplayerSynchronizer (assign in editor or create dynamically)
@export var sync: MultiplayerSynchronizer

# Signal from the game event (replace with actual signal connection)
signal sold_game_object(node: Node)

func _ready():
	if space_beam_target_path:
		space_beam_target = get_node(space_beam_target_path)
	register()

func register():
	# Connect to the global event that fires when an object is sold.
	# In the original, this was a GameEventPhotonView; here we use a signal.
	# The actual connection should be made by the game manager.
	# For demonstration, we assume the signal is connected externally.
	pass

func unregister():
	# Disconnect if needed
	pass

func advance(position: Vector3):
	# Called when a fat kobold is sold (host authoritative)
	kobold_count += 1
	emit_signal("objective_updated")
	if kobold_count >= max_kobolds:
		emit_signal("objective_completed")

func on_sold_object(node: Node):
	# Check if the sold object is a Kobold with fatSize >= 5
	if node is Kobold:
		var kobold: Kobold = node
		if kobold.get_genes().fat_size >= 5.0:
			network_advance(space_beam_target.global_position)

# Networking: only the host can call advance, but clients can request via RPC
@rpc("any_peer", "call_local")
func network_advance(position: Vector3):
	if is_multiplayer_authority():
		advance(position)
	else:
		rpc_id(1, "network_advance", position)

func save() -> Dictionary:
	return {
		"kobold_count": kobold_count
	}

func load(data: Dictionary):
	if data.has("kobold_count"):
		kobold_count = int(data["kobold_count"])
		emit_signal("objective_updated")

func get_title() -> String:
	return "%s %d/%d" % [title, kobold_count, max_kobolds]

func get_text_body() -> String:
	return description

# Called when the synchronizer updates (if using MultiplayerSynchronizer)
func _on_sync_update():
	# Automatically triggered when the synchronized state changes
	emit_signal("objective_updated")