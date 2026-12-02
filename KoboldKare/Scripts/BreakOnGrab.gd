extends RigidBody3D

# BreakOnGrab - simplified single-player version
# Original Unity script: BreakOnGrab.cs

var grabbed: bool = false
var source: AudioStreamPlayer3D

@export var disable_on_grab: Node3D

func _ready():
	source = get_node("AudioStreamPlayer3D") as AudioStreamPlayer3D
	if source == null:
		push_error("BreakOnGrab: Missing AudioStreamPlayer3D child")

func set_state(new_grabbed: bool) -> void:
	if grabbed == new_grabbed:
		return
	grabbed = new_grabbed
	if disable_on_grab:
		disable_on_grab.visible = !grabbed
		# Optionally disable processing to fully deactivate the node
		disable_on_grab.process_mode = Node.PROCESS_MODE_DISABLED if grabbed else Node.PROCESS_MODE_INHERIT
	# Freeze the rigidbody when grabbed (kinematic mode)
	freeze = !grabbed
	if grabbed and source:
		source.play()

func can_grab(kobold: Node) -> bool:
	return true

func on_grab(kobold_id: int) -> void:
	set_state(true)

func on_release(kobold_id: int, velocity: Vector3) -> void:
	# Optionally handle release behavior
	pass

func grab_transform() -> Transform3D:
	return global_transform
