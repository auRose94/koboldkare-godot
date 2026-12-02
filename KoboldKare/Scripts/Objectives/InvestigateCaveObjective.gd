extends Node
## InvestigateCaveObjective - Godot 4 port
## Replaces Photon with basic LAN multiplayer (authoritative host)
## Replaces Addressables/Steam Workshop with folder-based modding (not used here)

class_name InvestigateCaveObjective

signal objective_completed

@export var cave_area: Area3D
@export var description: String = "Investigate the cave"

var _detector_connected: bool = false

func _ready():
    # If we want to auto-register, we could call register() here, but the original calls Register() externally.
    pass

func register():
    if cave_area and not _detector_connected:
        cave_area.body_entered.connect(_on_body_entered)
        _detector_connected = true
        # Ensure we only react on the server (authoritative host)
        if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
            # If we are not the server, we still need to connect; the signal will only fire on the server anyway.
            pass

func unregister():
    if cave_area and _detector_connected:
        cave_area.body_entered.disconnect(_on_body_entered)
        _detector_connected = false

func _on_body_entered(body: Node3D):
    # Only process if we are the server (authoritative host)
    if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
        return
    # Check if the body is a Kobold (or has a Kobold in its parent chain)
    var kobold = _find_kobold(body)
    if kobold:
        trigger_complete()

func _find_kobold(node: Node) -> Node:
    # Check the node itself and its parents
    var current = node
    while current:
        if current.is_in_group("kobold"):
            return current
        current = current.get_parent()
    return null

func trigger_complete():
    # This should be overridden or emitted as a signal.
    # In the original, it calls TriggerComplete() on the base objective.
    # We'll emit a signal for the quest system to pick up.
    objective_completed.emit()

func get_text_body() -> String:
    return description