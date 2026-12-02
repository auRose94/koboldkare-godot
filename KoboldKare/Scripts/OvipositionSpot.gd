extends GenericUsable
## OvipositionSpot - Godot 4 port
## Replaces Photon with Godot's high-level MultiplayerAPI (ENet).
## Replaces Addressables/Steam with simple folder-based mod loading (if needed).

signal oviposition(kobold_id: int, egg_id: int)

@export var use_sprite: Texture2D
@export var station: AnimationStation
@export var egg_prefab: PackedScene
@export var egg_spawner: MultiplayerSpawner  # Optional; if not set, we spawn manually

var _read_only_stations: Array[AnimationStation] = []
var _last_egg_check_time: float = 0.0
const EGG_DELAY_SECONDS: float = 6.0

func _ready() -> void:
	# Setup stations
	_read_only_stations.append(station)
	# If egg_spawner not assigned, create one
	if not egg_spawner:
		egg_spawner = MultiplayerSpawner.new()
		egg_spawner.spawn_path = "."
		egg_spawner.spawn_function = _spawn_egg
		add_child(egg_spawner)
	# Ensure we are the authority on the server
	set_multiplayer_authority(1)  # Server ID = 1

signal ovipositioned(kobold_id: int, egg_id: int)

func get_sprite(kobold: Node) -> Texture2D:
	return use_sprite

func kobold_ready_to_lay_egg(k: Kobold) -> bool:
	var egg = ReagentDatabase.try_get_asset("Egg")
	if egg:
		return k.belly_container.get_volume_of(egg) > 5.0 and k.get_energy() >= 1.0
	return false

func can_use(k: Node) -> bool:
	return kobold_ready_to_lay_egg(k) and station.info.user == null

func local_use(k: Node) -> void:
	# Call the animation start on all peers (server authority)
	rpc("_begin_animation_rpc", k.get_multiplayer_authority(), 0)

@rpc("any_peer", "call_local")
func _begin_animation_rpc(kobold_id: int, anim_index: int) -> void:
	var kobold = get_tree().get_multiplayer().get_peer(kobold_id) # not ideal, but we'll use node path
	# In practice, we would have a reference to the character controller
	# Here we assume the Kobold has a method begin_animation
	var k = station.info.user
	if k:
		k.begin_animation(anim_index)

func use() -> void:
	_begin_egg_laying_routine()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() / 1000.0 - _last_egg_check_time < 3.0:
		return
	_last_egg_check_time = Time.get_ticks_msec() / 1000.0

	var k = station.info.user
	if k == null or not k.is_multiplayer_authority():
		return
	if not kobold_ready_to_lay_egg(k):
		return
	_begin_egg_laying_routine()

func _begin_egg_laying_routine() -> void:
	_last_egg_check_time = Time.get_ticks_msec() / 1000.0 + EGG_DELAY_SECONDS
	_egg_laying_routine()

func _egg_laying_routine() -> void:
	await get_tree().create_timer(EGG_DELAY_SECONDS).timeout
	var k = station.info.user
	if k == null or not k.is_multiplayer_authority():
		return
	if not k.try_consume_energy(1):
		return

	# Find a working penetrable, prefer vaginas
	var target_penetrable: Penetrable = null
	for penetrable in k.penetratables:
		if penetrable.is_female_exclusive_anatomy and penetrable.penetratable.is_active_and_enabled:
			target_penetrable = penetrable.penetratable
			break
	if target_penetrable == null:
		for penetrable in k.penetratables:
			if penetrable.penetratable.is_active_and_enabled and penetrable.is_female_exclusive_anatomy and penetrable.can_lay_egg:
				target_penetrable = penetrable.penetratable
				break
	if target_penetrable == null:
		for penetrable in k.penetratables:
			if penetrable.penetratable.is_active_and_enabled and penetrable.can_lay_egg:
				target_penetrable = penetrable.penetratable
				break

	var egg_volume: float = 0.0
	var egg_asset = ReagentDatabase.try_get_asset("Egg")
	if egg_asset:
		egg_volume = k.belly_container.get_volume_of(egg_asset)
		k.belly_container.override_reagent(egg_asset, 0.0)

	if target_penetrable == null:
		push_error("Kobold without a hole tried to make an egg!")
		return

	var path: CatmullSpline = target_penetrable.get_spline()
	var mixed_genes: KoboldGenes = k.get_genes()

	# Spawn the egg via MultiplayerSpawner (server authoritative)
	if not is_multiplayer_authority():
		return

	var egg: Node3D = egg_spawner.spawn()
	if egg == null:
		return
	egg.set_meta("genes", mixed_genes)
	egg.global_position = path.get_position_from_t(0.0)
	var velocity: Vector3 = path.get_velocity_from_t(0.0).normalized()
	egg.look_at(egg.global_position + velocity, Vector3.UP)

	# Set egg's reagent contents via RPC
	var egg_contents = ReagentContents.new()
	var scrambled = ReagentDatabase.try_get_asset("ScrambledEgg")
	if scrambled:
		egg_contents.add_mix(scrambled.get_reagent(egg_volume))

	egg.rpc("force_mix", egg_contents, k.get_multiplayer_authority(), GenericReagentContainer.InjectType.INJECT)

	# Emit signal with network IDs
	ovipositioned.emit(k.get_multiplayer_authority(), egg.get_multiplayer_authority())

	# Push animation
	var body: RigidBody3D = egg.get_node("RigidBody3D")  # assuming structure
	body.is_kinematic = true
	var push_amount: float = 0.0
	while push_amount < egg.get_world_length():
		var p: CatmullSpline = target_penetrable.get_spline()
		var pos: Vector3 = p.get_position_from_t(0.0)
		var tangent: Vector3 = p.get_velocity_from_t(0.0).normalized()
		push_amount += get_process_delta_time() * 0.15
		body.global_position = pos - tangent * push_amount
		await get_tree().process_frame
	body.is_kinematic = false

func get_animation_stations() -> Array[AnimationStation]:
	return _read_only_stations

func _spawn_egg(spawn_data: Dictionary) -> Node3D:
	# This is called by MultiplayerSpawner on all peers
	var egg = egg_prefab.instantiate()
	return egg

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		# Cleanup
		pass