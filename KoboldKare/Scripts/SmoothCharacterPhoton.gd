extends RigidBody3D
## SmoothCharacterPhoton - Ported from Unity to Godot 4
## Replaces Photon PUN with Godot's high-level MultiplayerAPI (ENet).
## Uses RPC-based state synchronization with interpolation.

const SERIALIZATION_RATE := 20.0  # Hz
const SMOOTH_TIME := 0.1

class Frame:
    var position: Vector3
    var rotation: Vector3
    var time: float

    func _init(pos: Vector3, rot, t: float) -> void:
        position = pos
        rotation = rot.get_euler() if rot is Quaternion else rot
        time = t

var ragdoller: Node  # Replace with your actual Ragdoller class
var controller_animator: Node  # Replace with your actual CharacterControllerAnimator class

var current_velocity: Vector3 = Vector3.ZERO
var last_frame: Frame
var new_frame: Frame
var init: bool = false

var _send_timer: float = 0.0
var _is_remote: bool = false

@onready var _is_authority: bool = is_multiplayer_authority()

func _ready() -> void:
    ragdoller = get_node_or_null("Ragdoller")
    controller_animator = get_node_or_null("CharacterControllerAnimator")
    if not ragdoller or not controller_animator:
        push_warning("Missing Ragdoller or CharacterControllerAnimator node.")
    
    var start_pos := global_position
    var start_rot := global_rotation
    last_frame = Frame.new(start_pos, start_rot, Time.get_ticks_msec() / 1000.0)
    new_frame = Frame.new(start_pos, start_rot, Time.get_ticks_msec() / 1000.0)

    # Set up multiplayer authority
    if not _is_authority:
        freeze = true  # Remote bodies are kinematic

func _process(delta: float) -> void:
    if _is_authority:
        # Update local physics state
        current_velocity = linear_velocity
        # Send state periodically
        _send_timer += delta
        if _send_timer >= 1.0 / SERIALIZATION_RATE:
            _send_timer = 0.0
            _send_state()
    else:
        # Interpolate remote state
        var time := Time.get_ticks_msec() / 1000.0 - (1.0 / SERIALIZATION_RATE)
        var diff := new_frame.time - last_frame.time
        if diff == 0.0:
            global_position = new_frame.position
            global_rotation = new_frame.rotation
            return
        var t := (time - last_frame.time) / diff
        t = clampf(t, -0.25, 1.25)
        var desired_pos := last_frame.position.lerp(new_frame.position, t)
        global_position = global_position.move_toward(desired_pos, SMOOTH_TIME)
        global_rotation = last_frame.rotation.slerp(new_frame.rotation, clampf(t, 0.0, 1.0))

func _send_state() -> void:
    # Send position, rotation, and timestamp to all remote peers
    var timestamp := Time.get_ticks_msec() / 1000.0
    rpc("_receive_state", global_position, global_rotation, timestamp)
    # Update local frame history
    last_frame = new_frame
    new_frame = Frame.new(global_position, global_rotation, timestamp)

@rpc("any_peer", "call_remote", "unreliable", 0)
func _receive_state(pos: Vector3, rot: Quaternion, time: float) -> void:
    if _is_authority:
        return
    last_frame = new_frame
    new_frame = Frame.new(pos, rot, time)
    if not init:
        last_frame = new_frame
        init = true

# --- Save/Load (replaces ISavable) ---
func save_to_json() -> Dictionary:
    var data := {}
    data["position"] = [global_position.x, global_position.y, global_position.z]
    var angle: float = global_rotation.y  # Yaw angle
    data["angle"] = angle
    return data

func load_from_json(data: Dictionary) -> void:
    var pos = data.get("position", [0.0, 0.0, 0.0])
    global_position = Vector3(pos[0], pos[1], pos[2])
    if data.has("angle"):
        var angle: float = data["angle"]
        global_rotation = Quaternion.from_euler(Vector3(0.0, angle, 0.0)).get_euler()