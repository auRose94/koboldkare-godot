class_name PhotonViewCallbacks
extends Node
## Simplified replacement for Photon.Pun callback interfaces.
## Network layer omitted for single-player Godot.

func on_pre_net_destroy(root_view: Node) -> void:
    pass

func on_owner_change(new_owner, previous_owner) -> void:
    pass

func on_controller_change(new_controller, previous_controller) -> void:
    pass