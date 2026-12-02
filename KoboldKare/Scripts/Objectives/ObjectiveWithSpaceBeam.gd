extends DragonMailObjective
class_name ObjectiveWithSpaceBeam
## ObjectiveWithSpaceBeam
## Replaces Photon with Godot's built-in MultiplayerAPI (ENetMultiplayerPeer).
## Spawns a "space beam" at a target using an RPC so all peers see it.

# The scene to spawn (space beam). Assign in the inspector.
@export var space_beam_scene: PackedScene

# The target node where the beam will appear.
@export var space_beam_target: Node3D

# The spawned instance (only valid on each peer).
var space_beam_instance: Node3D = null


func register() -> void:
	super.register()
	if space_beam_target == null:
		push_warning("ObjectiveWithSpaceBeam: Couldn't find target to spawn space beam.")
		return
	# Only the host (server) can spawn the beam.
	if not multiplayer.is_server():
		return
	# Call the RPC on all peers (including the local server).
	_spawn_space_beam.rpc(space_beam_target.global_position)


func unregister() -> void:
	super.unregister()
	# Only the host can destroy the beam.
	if not multiplayer.is_server():
		return
	# Call the RPC to destroy on all peers.
	_destroy_space_beam.rpc()


# RPC to spawn the beam at a given position.
@rpc("any_peer", "call_remote", "reliable")
func _spawn_space_beam(pos: Vector3) -> void:
	if space_beam_scene == null:
		push_error("ObjectiveWithSpaceBeam: space_beam_scene is not assigned.")
		return
	space_beam_instance = space_beam_scene.instantiate()
	space_beam_instance.global_position = pos
	# Original used Quaternion.AngleAxis(-90, Vector3.right) → rotate -90° around X.
	space_beam_instance.rotation_degrees = Vector3(-90, 0, 0)
	# Add to the current scene (or a dedicated container if needed).
	get_tree().current_scene.add_child(space_beam_instance)


# RPC to destroy the beam.
@rpc("any_peer", "call_remote", "reliable")
func _destroy_space_beam() -> void:
	if space_beam_instance:
		space_beam_instance.queue_free()
		space_beam_instance = null


# Editor validation (optional, kept for parity with Unity's OnValidate).
func _validate_property(property: Dictionary) -> void:
	pass