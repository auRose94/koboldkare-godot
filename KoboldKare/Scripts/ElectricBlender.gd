extends SuckingMachine
class_name ElectricBlender
## ElectricBlender - Ported from Unity C# to Godot 4 GDScript.
## Replaces Photon PUN with Godot's high-level MultiplayerAPI.
## Uses Godot's signal system instead of C# events.
## VisualEffect replaced with GPUParticles3D, AudioPack replaced with AudioStreamPlayer3D.

signal grinded_object(view_id: int, contents: Dictionary)

# Static listener list (C# `public static event GrindedObjectAction grindedObject;`)
static var _grinded_object_listeners: Array[Callable] = []

static func add_grinded_object_listener(action: Callable) -> void:
	if action not in _grinded_object_listeners:
		_grinded_object_listeners.append(action)

static func remove_grinded_object_listener(action: Callable) -> void:
	_grinded_object_listeners.erase(action)

@export var stream: FluidStream
@export var container: GenericReagentContainer
@export var poof: GPUParticles3D
@export var grind_sound: AudioStreamPlayer3D
@export var constructed: bool = true
var sucking_ids: Array = []

var _source: AudioStreamPlayer3D

func _ready() -> void:
	# Call base class setup (SuckingMachine)
	super()
	
	# Connect container change signal
	if container:
		container.change_connect(_on_fluid_changed)
	
	# Set up audio source if not already assigned
	if not _source:
		_source = AudioStreamPlayer3D.new()
		_source.max_distance = 10.0
		_source.unit_size = 1.0
		_source.attenuation_model = 1
		_source.bus = "Master"
		_source.stream = grind_sound.stream if grind_sound else null
		add_child(_source)
		_source.process_mode = Node.PROCESS_MODE_ALWAYS

func _exit_tree() -> void:
	# Disconnect signal to avoid leaks
	if container:
		container.change_disconnect(_on_fluid_changed)

func _on_fluid_changed(contents: ReagentContents, inject_type: int) -> void:
	# Trigger the stream effect when fluid changes
	if stream:
		stream.fire(container)

func _on_body_entered(body: Node3D) -> void:
	# Only proceed if the machine is constructed
	if not constructed:
		return
	# Call base class behavior (SuckingMachine)
	super(body)

# RPC method called when an object is swallowed
@rpc("any_peer", "call_local", "reliable")
func on_swallowed_rpc(view_id: int) -> void:
	if not constructed:
		return
	if view_id in sucking_ids:
		return
	sucking_ids.append(view_id)
	
	# Get the node from the view ID using a node group mapping
	var view = get_tree().get_first_node_in_group("view_" + str(view_id))
	if not view:
		return
	
	# Trigger poof effect
	if poof:
		poof.restart()
		poof.emitting = true
	
	# Play grind sound
	if _source:
		_source.play()
		_wait_then_disable_sound()
	
	# Get the container from the view
	var other_container = view.get_node_or_null("GenericReagentContainer") as GenericReagentContainer
	if other_container:
		var contents: ReagentContents = other_container.get_contents()
		# Add the contents to our container (host authoritative)
		if is_multiplayer_authority():
			container.add_mix(contents, GenericReagentContainer.InjectType.INJECT)
			grinded_object.emit(view_id, contents)
			for cb in _grinded_object_listeners.duplicate():
				cb.call(view_id, contents)
	
	# Call base class behavior (SuckingMachine)
	super(view_id)

func _wait_then_disable_sound() -> void:
	# Wait until the sound finishes playing, then disable the audio player
	while _source.playing:
		await get_tree().process_frame
	_source.stop()
	_source.stream_paused = false
	_source.playing = false
	# Optionally disable the node if needed
	_source.process_mode = Node.PROCESS_MODE_DISABLED