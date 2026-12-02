class_name BrainSwapperMachine
extends Node3D

# Signal emitted when two kobolds swap bodies
signal body_swapped(kobold_a, kobold_b)

# Static listener list (C# `public static event BodySwappedAction bodySwapped;`)
static var _body_swapped_listeners: Array[Callable] = []

static func add_body_swapped_listener(action: Callable) -> void:
	if action not in _body_swapped_listeners:
		_body_swapped_listeners.append(action)

static func remove_body_swapped_listener(action: Callable) -> void:
	_body_swapped_listeners.erase(action)

# Exported variables
@export var sleeping_sprite: Texture2D
@export var stations: Array[Node] = []
@export var lightning_node: NodePath
@export var thunder_sound: AudioStream
@export var brain_swap_sound: AudioStream
@export var constructed: bool = true

# Internal variables
var _read_only_stations: Array[Node] = []
var _brain_swap_sound_source: AudioStreamPlayer3D

func _ready():
	# Initialize read-only stations
	for station in stations:
		_read_only_stations.append(station)
	
	# Setup audio source
	_brain_swap_sound_source = AudioStreamPlayer3D.new()
	add_child(_brain_swap_sound_source)
	_brain_swap_sound_source.max_distance = 10.0
	_brain_swap_sound_source.attenuation_model = 1
	pass  # loop is on AudioStream, not AudioStreamPlayer3D

func get_sprite(kobold: Node) -> Texture2D:
	return sleeping_sprite

func can_use(kobold: Node) -> bool:
	if not constructed:
		return false
	for station in _read_only_stations:
		if station.user == null:
			return true
	return false

func local_use(kobold: Node):
	# Find first empty station and start animation
	for i in range(_read_only_stations.size()):
		if _read_only_stations[i].user == null:
			kobold.begin_animation()
			break
	# Start the swap timer
	_swap_after_time()

func _swap_after_time():
	await get_tree().create_timer(4.0).timeout
	
	# Check both stations are occupied
	if _read_only_stations[0].user == null or _read_only_stations[1].user == null:
		return
	
	var kobold_a = _read_only_stations[0].user
	var kobold_b = _read_only_stations[1].user
	
	# Swap positions (simplified body swap)
	var a_pos = kobold_a.global_position
	var b_pos = kobold_b.global_position
	kobold_a.global_position = b_pos
	kobold_b.global_position = a_pos
	
	# Swap money
	var money_a = kobold_a.get_money()
	var money_b = kobold_b.get_money()
	kobold_a.set_money(money_b)
	kobold_b.set_money(money_a)
	
	# Stop animations
	kobold_a.stop_animation()
	kobold_b.stop_animation()
	
	# Play effects
	_play_effects()
	
	# Emit signal
	body_swapped.emit(kobold_a, kobold_b)
	for cb in _body_swapped_listeners.duplicate():
		cb.call(kobold_a, kobold_b)

func _play_effects():
	if lightning_node:
		var lightning = get_node(lightning_node)
		if lightning:
			lightning.play()
	
	if thunder_sound:
		_brain_swap_sound_source.stream = thunder_sound
		_brain_swap_sound_source.play()
	
	if brain_swap_sound:
		_brain_swap_sound_source.stream = brain_swap_sound
		_brain_swap_sound_source.play()
