extends Area3D
class_name KoboldDelivery
## KoboldDelivery - a machine that dispenses kobolds for a price.
## Replaces Unity/Photon with Godot's built-in MultiplayerAPI (host authoritative).
## Mod loading: scans mods/kobolds/ for .scn scenes to use as the kobold prefab.

signal spawned_kobold(kobold_node)

# Static listener list (C# `public static event SpawnedKoboldAction spawnedKobold;`)
static var _spawned_kobold_listeners: Array[Callable] = []

static func add_spawned_kobold_listener(action: Callable) -> void:
	if action not in _spawned_kobold_listeners:
		_spawned_kobold_listeners.append(action)

static func remove_spawned_kobold_listener(action: Callable) -> void:
	_spawned_kobold_listeners.erase(action)

@export var use_sprite: Texture2D
@export var price_selector: int = 0  # 0..n, price = 50 + selected^2 * 50
@export var pop_out_location: Node3D
@export var poof: GPUParticles3D
@export var target_animator: AnimationPlayer
@export var floater: Label3D
@export var pop_pack: AudioStream
@export var constructed: bool = true

var audio_player: AudioStreamPlayer
var kobold_prefab: PackedScene

# Networking
var _spawner: MultiplayerSpawner
var _sync: MultiplayerSynchronizer

func _ready():
	# Audio setup
	audio_player = AudioStreamPlayer.new()
	audio_player.volume_db = 0.0
	add_child(audio_player)
	audio_player.stream = pop_pack

	# Load kobold prefab from mods folder (first .scn found)
	_load_kobold_prefab()

	# Networking: create spawner for kobolds
	_spawner = MultiplayerSpawner.new()
	_spawner.spawn_function = _spawn_kobold
	add_child(_spawner)

	# Synchronize price selector and constructed state
	_sync = MultiplayerSynchronizer.new()
	_sync.root_path = get_path()
	_sync.replication_config = SceneReplicationConfig.new()
	_sync.replication_config.add_property(NodePath("price_selector"))
	_sync.replication_config.add_property(NodePath("constructed"))
	add_child(_sync)

	# Connect to rotation signal (if any) - we'll just use a simple setter
	# In original, priceSelector.rotated was connected. We'll expose a method.

func _load_kobold_prefab():
	var mod_dir = "res://mods/kobolds"
	if not DirAccess.dir_exists_absolute(mod_dir):
		push_warning("Mod directory not found: " + mod_dir)
		return
	var dir = DirAccess.open(mod_dir)
	if dir == null:
		push_error("Cannot open mod directory: " + mod_dir)
		return
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".scn"):
			var scene_path = mod_dir + "/" + file_name
			kobold_prefab = load(scene_path)
			if kobold_prefab:
				break
		file_name = dir.get_next()
	dir.list_dir_end()
	if not kobold_prefab:
		push_warning("No kobold prefab found in mods/kobolds, using fallback if any")

func get_price() -> float:
	return 50.0 + price_selector * price_selector * 50.0

func set_price_selector(new_value: int):
	price_selector = max(0, new_value)
	_update_floater()

func _update_floater():
	if floater:
		floater.text = "$%.2f" % get_price()

func can_use(kobold: Node) -> bool:
	if not constructed:
		return false
	# Assume kobold has a method has_money(amount)
	if kobold.has_method("has_money"):
		return kobold.has_money(get_price())
	return false

func local_use(kobold: Node):
	if not can_use(kobold):
		return
	if kobold.has_method("charge_money"):
		kobold.charge_money(get_price())
	# Call the server to actually dispense
	if multiplayer.is_server():
		use()
	else:
		rpc_id(1, "_server_use")

@rpc("any_peer", "call_local", "reliable")
func _server_use():
	if multiplayer.is_server():
		use()

func use():
	# This runs on the server (authoritative)
	if not multiplayer.is_server():
		return
	_dispense_kobold()

func _dispense_kobold():
	target_animator.play("Dispense")
	await get_tree().create_timer(2.0).timeout
	if not is_instance_valid(self):
		return
	# Trigger poof effect
	if poof:
		poof.restart()
	# Generate genes
	var genes = _generate_random_genes()
	var spawn_data = {
		"genes": genes,
		"is_player": false
	}
	# Spawn the kobold via the spawner
	var kobold_node = _spawner.spawn(spawn_data)
	# Emit signal
	spawned_kobold.emit(kobold_node)
	for cb in _spawned_kobold_listeners.duplicate():
		cb.call(kobold_node)
	# Play audio
	if audio_player and pop_pack:
		audio_player.stream = pop_pack
		audio_player.play()

func _spawn_kobold(spawn_data: Dictionary) -> Node:
	if kobold_prefab == null:
		push_error("No kobold prefab loaded")
		return null
	var kobold = kobold_prefab.instantiate()
	var spawn_pos = pop_out_location.global_position if pop_out_location else global_position
	kobold.global_position = spawn_pos
	if kobold.has_method("set_genes"):
		kobold.set_genes(spawn_data.get("genes", {}))
	return kobold

func _generate_random_genes() -> Dictionary:
	return {
		"strength": randf_range(0.0, 1.0),
		"agility": randf_range(0.0, 1.0),
		"intelligence": randf_range(0.0, 1.0),
		"color": Color(randf(), randf(), randf())
	}
# Interaction detection (Area3D)
func _on_body_entered(body: Node3D):
	if body.has_method("try_use_machine"):
		body.try_use_machine(self)

func _on_body_exited(body: Node3D):
	# Optional: clear interaction
	pass

# Called by player when they want to use this machine
func try_use(kobold: Node):
	if not can_use(kobold):
		return
	local_use(kobold)

# For price selector UI
func rotate_price_selector(direction: int):
	set_price_selector(price_selector + direction)