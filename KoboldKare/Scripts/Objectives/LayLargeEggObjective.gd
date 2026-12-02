extends BreedKoboldObjective
class_name LayLargeEggObjective

# Ported from Unity C# script (LayLargeEggObjective.cs) to Godot 4 GDScript.
# Uses Godot's high-level MultiplayerAPI (ENet) for LAN networking.
# Replaces Photon.Pun with rpc calls; host is authoritative.

func _on_oviposit(kobold_id: int, egg_id: int) -> void:
	# Get the egg node from the scene tree.
	# In this port we assume the egg_id matches the node's name (or a global registry).
	var egg_node = get_node_or_null(str(egg_id))
	if egg_node == null:
		return

	# Access the GenericReagentContainer child (volume check).
	var reagent_container = egg_node.get_node_or_null("GenericReagentContainer")
	if reagent_container and reagent_container.volume > 60.0:
		# Compose the identifier string as in the original.
		var id_string = str(kobold_id) + str(egg_id)
		var egg_pos = egg_node.global_position

		# Network update: host executes locally, clients send RPC to host.
		if multiplayer.is_server():
			_network_advance(egg_pos, id_string)
		else:
			rpc_id(1, "_network_advance", egg_pos, id_string)

@rpc("any_peer", "call_local", "reliable")
func _network_advance(pos: Vector3, id_string: String) -> void:
	# This runs on the host and then replicates to all peers.
	# In the original, ObjectiveManager.NetworkAdvance was called.
	# Here we simply print; in a full port you would update the objective state.
	print("Large egg laid at ", pos, " with ID: ", id_string)