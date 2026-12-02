extends Node3D
## RotateSelectorUsable - converted from Unity C# to Godot 4 GDScript.
## Replaces Photon with Godot's MultiplayerSynchronizer for LAN sync.
## Modding support is not needed in this component; it is handled elsewhere.

signal rotated(new_value: int)

@export var use_sprite: Texture2D
@export var spinny_wheel: Node3D
@export var select_pack: AudioStream
@export var constructed: bool = true

const MAX_SELECTIONS: int = 4

var selected_mode: int = 0
var start_rotation: Vector3
var audio_player: AudioStreamPlayer3D
var is_authority: bool:
    get:
        return is_multiplayer_authority()

func _ready() -> void:
    if spinny_wheel:
        start_rotation = spinny_wheel.rotation
    else:
        push_warning("spinny_wheel not assigned")
        start_rotation = Vector3.ZERO

    # Set up audio player
    audio_player = AudioStreamPlayer3D.new()
    audio_player.stream = select_pack
    audio_player.max_distance = 10.0
    audio_player.unit_size = 1.0
    audio_player.attenuation_model = 1
    pass  # playback_type stub
    audio_player.bus = "Master"
    add_child(audio_player)

    # Configure multiplayer synchronizer (if not already present)
    if not has_node("MultiplayerSynchronizer"):
        var sync = MultiplayerSynchronizer.new()
        sync.name = "MultiplayerSynchronizer"
        sync.root_path = get_path()
        sync.replication_config = MultiplayerReplicationConfig.new()
        sync.replication_config.register_property("selected_mode", 0)
        add_child(sync)
    else:
        var sync = get_node("MultiplayerSynchronizer")
        if sync.replication_config == null:
            sync.replication_config = MultiplayerReplicationConfig.new()
        sync.replication_config.register_property("selected_mode", 0)

func can_use(_kobold: Node3D) -> bool:
    return constructed

func get_sprite(_kobold: Node3D) -> Texture2D:
    return use_sprite

func set_selected(select: int) -> void:
    var new_value = select % MAX_SELECTIONS
    if new_value == selected_mode:
        return
    selected_mode = new_value
    if spinny_wheel:
        # Rotate around -X axis (right vector) by angle
        var angle = selected_mode * TAU / MAX_SELECTIONS
        spinny_wheel.rotation = (start_rotation as Vector3).rotated(Vector3.RIGHT, -angle)
    rotated.emit(selected_mode)

func get_selected() -> int:
    return selected_mode

func use() -> void:
    if not is_authority:
        # Request server to perform the action
        use.rpc_id(1)  # Assume server is peer 1
        return
    set_selected(selected_mode + 1)
    # Play audio
    if audio_player and select_pack:
        audio_player.stream = select_pack
        audio_player.play()
        # Disable after clip length + 0.1s
        _disable_audio_after_time(audio_player.stream.get_length() + 0.1)

func _disable_audio_after_time(delay: float) -> void:
    await get_tree().create_timer(delay).timeout
    if audio_player:
        audio_player.stop()

# RPC to request use from clients
@rpc("any_peer", "call_remote", "reliable")
func use_rpc() -> void:
    if is_authority:
        use()

func save() -> Dictionary:
    var data = {
        "selected": selected_mode
    }
    return data

func load_data(data: Dictionary) -> void:
    if data.has("selected"):
        set_selected(int(data["selected"]))

# Optional: handle multiplayer synchronization manually if needed
# The MultiplayerSynchronizer will automatically sync selected_mode.