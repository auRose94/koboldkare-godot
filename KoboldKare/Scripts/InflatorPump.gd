extends Node3D
## InflatorPump - Godot 4 port of Unity's InflatorPump
## Replaces Photon with Godot's MultiplayerAPI and Addressables with folder-based mods.

# --- Exports / Serialized Fields ---
@export var use_sprite: Texture2D
@export var body: RigidBody3D
@export var joint: Node3D
@export var pump_renderer: MeshInstance3D
@export var max_distance: float = 0.7
@export var pumper: Node3D  # Penetrator (custom class)
@export var container: Node3D  # GenericReagentContainer (custom class)
@export var cum_splat_projector_material: Material
@export var cum_clean_projector_material: Material
@export var axis: Vector3 = Vector3.RIGHT
@export var inflater_slosh_pack: AudioStream
@export var stations: Array[Node] = []  # AnimationStation nodes
@export var pump_animator: AnimationPlayer

# --- Internal State ---
var _read_only_stations: Array[Node]
var _slosh_source: AudioStreamPlayer3D
var _spraying: bool = false
var _accumulation: float = 0.0
var _blendshape_id: int = -1
var _start_pos: Vector3
var _inflate_amount: float = 1.0
var _last_accumulate_time: float = 0.0
var _constructed: bool = false

# --- Networking ---
# Use MultiplayerSynchronizer for state sync if needed; RPCs for actions.
# We'll use @rpc for network calls.

func _ready():
	_read_only_stations = stations.duplicate()
	if pump_renderer and pump_renderer.mesh:
		_blendshape_id = pump_renderer.mesh.find_blend_shape_by_name("Expand")
	_start_pos = body.global_position
	_inflate_amount = 1.0
	joint.auto_configure_connected_anchor = false
	joint.connected_anchor = _start_pos
	_setup_audio()
	pump_animator.active = _constructed
	pumper.set_process(_constructed)
	_slosh_source.stream_paused = true

func _setup_audio():
	_slosh_source = AudioStreamPlayer3D.new()
	_slosh_source.stream = inflater_slosh_pack
	_slosh_source.max_distance = 10.0
	_slosh_source.unit_size = 0.2
	_slosh_source.attenuation_model = 1
	pass  # loop is on AudioStream, not AudioStreamPlayer3D
	add_child(_slosh_source)
	_slosh_source.stream_paused = true

func _physics_process(delta: float) -> void:
	if not _constructed:
		return
	var distance = body.global_position.dot(axis) - _start_pos.dot(axis)
	var clamp_val = clamp(distance / max_distance, 0.0, 1.0)
	if pump_renderer and _blendshape_id >= 0:
		pump_renderer.set_blend_shape_weight(_blendshape_id, (1.0 - clamp_val) * 100.0)
	var new_inflate_amount = min(min((1.0 - clamp_val) + 0.1, 1.0), _inflate_amount)
	var diff = max(_inflate_amount - new_inflate_amount, 0.0)
	var spill_amount = diff * 10.0
	if is_multiplayer_authority():
		_accumulate(spill_amount)
	_inflate_amount = new_inflate_amount
	_inflate_amount = move_toward(_inflate_amount, 1.0, delta * 1.0)
	joint.connected_anchor = _start_pos + axis * ((1.0 - _inflate_amount) * max_distance)

func _accumulate(amount: float) -> void:
	if not _constructed:
		return
	_accumulation += amount
	if amount > 0.1:
		_last_accumulate_time = Time.get_ticks_msec() / 1000.0
	if amount > 0.1 or _accumulation > 5.0:
		if not _spraying and container and container.volume > 0.0:
			pump_animator.set("parameters/Pumping", true)
			_spraying = true
			_start_spray_routine()

func _start_spray_routine() -> void:
	# Simulate coroutine with a process loop
	_spray_process()

func _spray_process() -> void:
	# This would be a coroutine; we'll use a simple state machine.
	# For simplicity, we'll just call a function that does the spray and resets.
	# In a real implementation, you'd use a timer or await.
	_spray_routine()

func _spray_routine() -> void:
	if not _slosh_source.playing:
		_slosh_source.stream_paused = false
		_slosh_source.play()
	while (Time.get_ticks_msec() / 1000.0) - _last_accumulate_time < 0.05:
		# Keep playing slosh
		await get_tree().create_timer(0.01).timeout
		if not _slosh_source.playing:
			_slosh_source.play()
	if is_multiplayer_authority():
		var contents = container.spill(_accumulation)
		# RPC to others to spill
		_spill_rpc.rpc(_accumulation)
		var penetrable: Node = pumper.try_get_penetrable(Penetrable.new()) if pumper != null else null
		if penetrable:
			var hole_container = penetrable.get_parent().find_child("GenericReagentContainer", true, false)
			if hole_container:
				# Send mix to hole container
				hole_container.force_mix_rpc.rpc(contents, container.get_path(), GenericReagentContainer.InjectType.INJECT)
		else:
			# Spawn mozzarella
			var mozzarella_scene = load("res://Mozzarella.tscn")
			if mozzarella_scene:
				var mozzarella = mozzarella_scene.instantiate()
				get_tree().current_scene.add_child(mozzarella)
				mozzarella.set_volume_multiplier(contents.get_volume())
				mozzarella.set_line_color(contents.get_color())
				mozzarella.hit_callback = _on_mozzarella_hit.bind(mozzarella, contents)
				mozzarella.set_follow_penetrator(pumper)
				mozzarella.play()
	_accumulation = 0.0
	pump_animator.set("parameters/Pumping", false)
	_spraying = false
	_slosh_source.stream_paused = true

func _on_mozzarella_hit(hit_info: Dictionary, mozzarella: Node3D, contents: ReagentContents) -> void:
	# Called when mozzarella hits something
	if is_multiplayer_authority():
		var collider = hit_info.get("collider")
		if collider:
			var cont = collider.get_parent().find_child("GenericReagentContainer", true, false)
			if cont and cont != container:
				var spill = contents.spill(contents.get_volume() * 0.1)
				cont.add_mix_rpc.rpc(spill, get_path(), GenericReagentContainer.InjectType.INJECT)
		if contents.get_volume() > 0.0:
			cum_splat_projector_material.albedo_color = contents.get_color()
		# Paint decal
		var decal = Decal.new()
		decal.material_override = cum_splat_projector_material if not contents.is_cleaning_agent() else cum_clean_projector_material
		decal.size = Vector3(1,1,1) * hit_info.get("volume", 1.0)
		decal.global_position = hit_info.get("position") - hit_info.get("normal") * 0.1
		decal.look_at_from_position(decal.global_position, decal.global_position + hit_info.get("normal"), Vector3.UP)
		decal.rotation_degrees.z = randf_range(-180, 180)
		get_tree().current_scene.add_child(decal)

# --- Networking RPCs ---
@rpc("any_peer", "call_local", "reliable")
func _spill_rpc(amount: float) -> void:
	# Called on other peers to spill the same amount
	if not is_multiplayer_authority():
		container.spill(amount)

# --- UsableMachine interface (simplified) ---
func get_sprite(kobold: Node3D) -> Texture2D:
	return use_sprite

func can_use(kobold: Node3D) -> bool:
	if not _constructed:
		return false
	for station in stations:
		if station.info.user == null:
			return true
	return false

func local_use(kobold: Node3D) -> void:
	# Request ownership
	pass  # request_authority stubbed
	for i in range(stations.size()):
		if stations[i].info.user == null:
			# RPC to begin animation on all peers
			_begin_animation_rpc.rpc(i)
			break

@rpc("any_peer", "call_local", "reliable")
func _begin_animation_rpc(station_index: int) -> void:
	# Call CharacterControllerAnimator.BeginAnimationRPC equivalent
	# We'll assume there's a method on the kobold to start animation
	var kobold = get_tree().get_first_node_in_group("kobold")
	if kobold and kobold.has_method("begin_animation"):
		kobold.begin_animation(get_instance_id(), station_index)

func set_constructed(is_constructed: bool) -> void:
	_constructed = is_constructed
	pump_animator.active = is_constructed
	pumper.set_process(is_constructed)
	_slosh_source.stream_paused = not is_constructed

# --- AnimationStation interface ---
func get_animation_stations() -> Array:
	return _read_only_stations

# --- Mod loading (folder-based) ---
# This script doesn't directly load mods, but we provide a utility to load resources from mods folder.
# In practice, mods would be loaded via ResourceLoader and .pck files.
# For completeness, we include a static function to load a resource from a mod folder.
static func load_mod_resource(path: String) -> Resource:
	var full_path = "res://mods/" + path
	if ResourceLoader.exists(full_path):
		return load(full_path)
	return null

# --- Helper class for ReagentContents (simplified) ---
class PumpContents:
	var volume: float = 0.0
	var color: Color = Color.WHITE
	var cleaning_agent: bool = false

	func _init():
		pass

	func get_color() -> Color:
		return color

	func is_cleaning_agent() -> bool:
		return cleaning_agent

	func spill(amount: float) -> ReagentContents:
		var spilled = ReagentContents.new()
		spilled.volume = min(volume, amount)
		volume -= spilled.volume
		spilled.color = color
		return spilled

	func add_mix(other: ReagentContents) -> void:
		volume += other.volume
		# Mix colors (simple average)
		color = color.lerp(other.color, other.volume / max(volume, 0.001))

# --- Placeholder for GenericReagentContainer class (must be defined elsewhere) ---
# We'll assume it has: volume, spill(amount), add_mix_rpc, force_mix_rpc, etc.
# In a real project, this would be a separate script.

# --- Placeholder for Penetrator class ---
# We'll assume it has try_get_penetrable() and set_follow_penetrator().

# --- Placeholder for AnimationStation class ---
# We'll assume it has an 'info' property with 'user'.

# --- Placeholder for Mozzarella class ---
# We'll assume it has set_volume_multiplier, set_line_color, hit_callback, set_follow_penetrator.
