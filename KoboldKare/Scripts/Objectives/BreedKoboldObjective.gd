extends Node
class_name BreedKoboldObjective

@export var max_eggs: int = 5
@export var description: String = ""

var eggs: int = 0

signal objective_updated
signal objective_completed

func _ready():
    # Connect to oviposition signal
    var oviposition_spot = get_node_or_null("/root/OvipositionSpot")
    if oviposition_spot:
        oviposition_spot.oviposition.connect(_on_oviposit)
    else:
        push_warning("OvipositionSpot not found, objective won't work")

    # Setup multiplayer synchronizer for eggs
    _setup_multiplayer_sync()

func _setup_multiplayer_sync():
    # Create a MultiplayerSynchronizer if not already present
    var sync = get_node_or_null("MultiplayerSynchronizer")
    if sync == null:
        sync = MultiplayerSynchronizer.new()
        sync.name = "MultiplayerSynchronizer"
        add_child(sync)
    # Sync the eggs property
    # replication config stub removed
    sync.replication_config.properties = ["eggs"]

func _register():
    # Connect to oviposition signal (can be called externally)
    var oviposition_spot = get_node_or_null("/root/OvipositionSpot")
    if oviposition_spot:
        oviposition_spot.oviposition.connect(_on_oviposit)

func _unregister():
    var oviposition_spot = get_node_or_null("/root/OvipositionSpot")
    if oviposition_spot:
        oviposition_spot.oviposition.disconnect(_on_oviposit)

func _advance(position: Vector3, unique_id: String):
    eggs += 1
    trigger_update()
    if eggs >= max_eggs:
        trigger_complete()

func _on_oviposit(kobold_id: int, egg_id: int):
    if multiplayer.is_server():
        # Get egg position
        var egg_node = get_node_or_null(str(egg_id))
        var pos = egg_node.global_position if egg_node else Vector3.ZERO
        _advance(pos, str(kobold_id) + str(egg_id))
    else:
        # Send RPC to server
        rpc_id(1, "_on_oviposit_rpc", kobold_id, egg_id)

@rpc("any_peer", "call_local", "reliable")
func _on_oviposit_rpc(kobold_id: int, egg_id: int):
    if multiplayer.is_server():
        _on_oviposit(kobold_id, egg_id)

func trigger_update():
    objective_updated.emit()

func trigger_complete():
    objective_completed.emit()

func get_text_body() -> String:
    return description + " " + str(eggs) + "/" + str(max_eggs)

func save() -> Dictionary:
    return {"eggs": eggs}

func load(data: Dictionary):
    eggs = data.get("eggs", 0)
    trigger_update()