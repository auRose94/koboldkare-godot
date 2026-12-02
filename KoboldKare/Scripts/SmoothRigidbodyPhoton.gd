extends RigidBody3D
# SmoothRigidbodyPhoton adapted to Godot 4 MultiplayerAPI.
# Replaces Photon with Godot's high-level multiplayer.
# Replaces quantization with simple float sync (acceptable per requirements).
# Replaces SimpleJSON with Godot's JSON/Dictionary.

# Frame data as dictionaries (position, rotation, time)
var _last_frame := {
	"position": Vector3.ZERO,
	"rotation": Vector3.ZERO,
	"time": 0.0
}
var _new_frame := {
	"position": Vector3.ZERO,
	"rotation": Vector3.ZERO,
	"time": 0.0
}
var _init := false

# Network send rate (Hz)
const SEND_INTERVAL := 0.1  # 10 Hz
var _send_timer := 0.0

func _ready() -> void:
	# Initialize frames with current transform
	var now := Time.get_ticks_msec() / 1000.0
	_last_frame = {
		"position": global_position,
		"rotation": global_rotation,
		"time": now
	}
	_new_frame = _last_frame.duplicate()

func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		# Local authority: simulate physics
		freeze = false
		# Update frames for potential switching (optional)
		_last_frame = _new_frame
		_new_frame = {
			"position": global_position,
			"rotation": global_rotation,
			"time": Time.get_ticks_msec() / 1000.0
		}
		# Send state at a fixed rate
		_send_timer += delta
		if _send_timer >= SEND_INTERVAL:
			_send_timer = 0.0
			_send_state.rpc(global_position, global_rotation)
	else:
		# Remote: freeze physics and interpolate
		freeze = true
		var now := Time.get_ticks_msec() / 1000.0
		# Compensate for network latency (use one send interval as estimate)
		var time := now - SEND_INTERVAL
		var diff: float = _new_frame["time"] - _last_frame["time"]
		if diff == 0.0:
			global_position = _new_frame["position"]
			global_rotation = _new_frame["rotation"]
		else:
			var t: float = (time - _last_frame["time"]) / diff
			t = clamp(t, -0.25, 1.25)
			global_position = _last_frame["position"].lerp(_new_frame["position"], t)
			global_rotation = _last_frame["rotation"].slerp(_new_frame["rotation"], t)

@rpc("any_peer", "unreliable")
func _send_state(pos: Vector3, rot: Vector3) -> void:
	# Called on remote peers when receiving state
	if is_multiplayer_authority():
		return  # Ignore if we are the authority (shouldn't happen, but safe)
	_last_frame = _new_frame
	_new_frame = {
		"position": pos,
		"rotation": rot,
		"time": Time.get_ticks_msec() / 1000.0
	}
	if not _init:
		_last_frame = _new_frame
		_init = true

# Save/Load using Godot Dictionary (JSON-compatible)
func Save() -> Dictionary:
	var data := {}
	data["position.x"] = global_position.x
	data["position.y"] = global_position.y
	data["position.z"] = global_position.z
	var q := global_transform.basis.get_rotation_quaternion()
	data["rotation.x"] = q.x
	data["rotation.y"] = q.y
	data["rotation.z"] = q.z
	data["rotation.w"] = q.w
	return data

func Load(data: Dictionary) -> void:
	global_position = Vector3(
		float(data.get("position.x", 0.0)),
		float(data.get("position.y", 0.0)),
		float(data.get("position.z", 0.0))
	)
	if data.has("rotation.x"):
		var q := Quaternion(
			float(data["rotation.x"]),
			float(data["rotation.y"]),
			float(data["rotation.z"]),
			float(data["rotation.w"])
		)
		global_rotation = q.get_euler()