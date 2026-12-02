extends RigidBody3D
class_name Fruit

# Exports
@export var item_particles: GPUParticles3D
@export var gib_splash: PackedScene
@export var starting_reagent: Resource
@export var fruit_inflater: Node
@export var start_frozen: bool = true
@export var gib_sound: AudioStream
@export var gibber: PackedScene
@export var center_transform: Node3D

# Internal
var body: RigidBody3D
var container: GenericReagentContainer
var renderers: Array = []
var health: float = 100.0
var frozen: bool = true

# Network synchronization
@onready var sync = get_node_or_null("MultiplayerSynchronizer")

func _ready() -> void:
	body = self
	renderers = find_children("", "GeometryInstance3D", true, false)
	container = GenericReagentContainer.new()
	container.container_type = GenericReagentContainer.ContainerType.MOUTH
	add_child(container)
	
	# Setup inflatable transform listener
	if fruit_inflater:
		var inflatable_transform = InflatableTransform.new()
		inflatable_transform.set_target(self)
		fruit_inflater.add_listener(inflatable_transform)
		fruit_inflater.enable()
	
	if container:
		container.contents_changed.connect(_on_reagent_contents_changed)
	if starting_reagent and starting_reagent.reagent:
		container.get_contents().add_mix(starting_reagent.reagent.get_reagent(starting_reagent.volume), container)
		_on_reagent_contents_changed(container.get_contents(), GenericReagentContainer.InjectType.INJECT)
	
	if center_transform == null:
		center_transform = self
	
	# Network setup
	if not is_multiplayer_authority():
		set_process_input(false)
		set_physics_process(false)
	
	# Start
	SpoilableHandler.add_spoilable(self)
	set_frozen(start_frozen)
	PlayAreaEnforcer.add_tracked_object(self)
	
	# Trigger spawn event (only on server)
	if is_multiplayer_authority():
		FarmSpawnEventHandler.trigger_produce_spawn(self)

func _exit_tree() -> void:
	SpoilableHandler.remove_spoilable(self)
	PlayAreaEnforcer.remove_tracked_object(self)

# --- Networking ---
func _setup_sync() -> void:
	sync.set_sync_interval(0.1)
	sync.sync_property("frozen")
	sync.sync_property("health")

func _on_reagent_contents_changed(contents: ReagentContents, type: GenericReagentContainer.InjectType) -> void:
	fruit_inflater.set_size(max(1.0 + contents.volume / 20.0, 0.15), self)

func _on_body_entered(collision: CollisionObject3D) -> void:
	if collision is RigidBody3D:
		var other: RigidBody3D = collision
		if !other.is_kinematic() and other.linear_velocity.length() > 0.1:
			set_frozen(false)

# --- Interaction ---
func interact_to(world_position: Vector3, world_rotation: Quaternion) -> void:
	pass

func on_interact(kobold) -> void:
	set_frozen(false)

func on_end_interact() -> void:
	pass

func physics_grabbable() -> bool:
	return true

func can_grab(kobold) -> bool:
	return true

func grab_transform() -> Node3D:
	return center_transform

# --- Damage & Health ---
func get_health() -> float:
	return health

func _free_gib(gi: Node) -> void:
	gi.queue_free()

func die() -> void:
	var gib_instance: Node = null
	if gibber:
		gib_instance = gibber.instantiate()
		gib_instance.global_position = global_position
		get_parent().add_child(gib_instance)
		var effect = gib_instance.get_node("VisualEffect") as GPUParticles3D
		if effect:
			effect.set("color", container.get_color())
	if gib_sound:
		GameManager.instance.spawn_audio_clip_in_world(gib_sound, global_position)
	# Destroy after 5 seconds on server
	if is_multiplayer_authority():
		if gib_instance != null:
			get_tree().create_timer(5.0).timeout.connect(_free_gib.bind(gib_instance))
		queue_free()

@rpc("any_peer", "call_local")
func damage(amount: float) -> void:
	if is_multiplayer_authority():
		health -= amount
		if health <= 0.0:
			die()
			health = 0.0

func heal(amount: float) -> void:
	if is_multiplayer_authority():
		health += amount

@rpc("any_peer", "call_local")
func on_grab_rpc(kobold_id: int) -> void:
	if is_multiplayer_authority():
		set_frozen(false)

@rpc("any_peer", "call_local")
func on_release_rpc(kobold_id: int, velocity: Vector3) -> void:
	if is_multiplayer_authority():
		pass

# --- Spoilable ---
func on_spoil() -> void:
	die()

# --- Save/Load ---
func save(node: Dictionary) -> void:
	node["frozen"] = frozen
	node["health"] = health

func load(node: Dictionary) -> void:
	set_frozen(node.get("frozen", true))
	health = node.get("health", 100.0)

# --- Helpers ---
func set_frozen(value: bool) -> void:
	frozen = value
	if item_particles:
		item_particles.emitting = value
	if value:
		freeze = true
		# Set all axes frozen
		set_axis_lock(PhysicsServer3D.BODY_AXIS_LINEAR_X, true)
		set_axis_lock(PhysicsServer3D.BODY_AXIS_LINEAR_Y, true)
		set_axis_lock(PhysicsServer3D.BODY_AXIS_LINEAR_Z, true)
		set_axis_lock(PhysicsServer3D.BODY_AXIS_ANGULAR_X, true)
		set_axis_lock(PhysicsServer3D.BODY_AXIS_ANGULAR_Y, true)
		set_axis_lock(PhysicsServer3D.BODY_AXIS_ANGULAR_Z, true)
	else:
		set_axis_lock(PhysicsServer3D.BODY_AXIS_LINEAR_X, false)
		set_axis_lock(PhysicsServer3D.BODY_AXIS_LINEAR_Y, false)
		set_axis_lock(PhysicsServer3D.BODY_AXIS_LINEAR_Z, false)
		set_axis_lock(PhysicsServer3D.BODY_AXIS_ANGULAR_X, false)
		set_axis_lock(PhysicsServer3D.BODY_AXIS_ANGULAR_Y, false)
		set_axis_lock(PhysicsServer3D.BODY_AXIS_ANGULAR_Z, false)

func get_frozen() -> bool:
	return frozen

# --- Network callbacks ---
func _process(_delta: float) -> void:
	if is_multiplayer_authority():
		# Server updates sync
		sync.set_sync_data({"frozen": frozen, "health": health})

func _on_synchronizer_sync(data: Dictionary) -> void:
	if not is_multiplayer_authority():
		frozen = data.get("frozen", true)
		health = data.get("health", 100.0)
		set_frozen(frozen)
		# Update container color? Not needed here.

# --- Other ---
func _on_photon_instantiate(info) -> void:
	# This is called when the object is spawned (we replace with our own spawner)
	pass
