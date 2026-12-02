extends Node3D
class_name Projectile

# ------------------------------------------------------------------------------
# Projectile - a fluid projectile that flies, splashes, and applies reagents.
# Ported from Unity C# with Photon to Godot 4 MultiplayerAPI (ENet).
# Networking is host-authoritative; clients simulate locally and sync state.
# Modding: Assets are loaded via Godot's ResourceLoader (mods folder) if needed.
# ------------------------------------------------------------------------------

# --- Exports / Node references ---
@export var splash: Node3D
@export var projectile: Node3D
@export var splash_sound: AudioPack
@export var splash_effect: GPUParticles3D
@export var projectile_blob: MeshInstance3D
@export var decal_projector: Material
@export var decal_projector_subtractive: Material
@export var decal_radius: float = 0.2
@export var decal_depth: float = 0.5

# --- Physics ---
var velocity: Vector3 = Vector3.ZERO
var ignore_colliders: Dictionary = {}  # Dictionary of collider instance IDs -> true

# --- Reagent contents ---
var contents: ReagentContents = ReagentContents.new()

# --- Genes (inherited from GeneHolder in original) ---
var genes: KoboldGenes = null

# --- Audio ---
var splash_sound_source: AudioStreamPlayer3D
var _last_hit: Dictionary = {}
var _splash_handling := false
var _splashed := false

# --- Network sync ---
@onready var sync: MultiplayerSynchronizer = $MultiplayerSynchronizer
@onready var spawner: MultiplayerSpawner = get_node_or_null("MultiplayerSpawner")

# ------------------------------------------------------------------------------
# Lifecycle
# ------------------------------------------------------------------------------
func _setup_sync() -> void:
	if sync == null:
		sync = MultiplayerSynchronizer.new()
		sync.name = "MultiplayerSynchronizer"
		add_child(sync)
	_configure_sync(sync)

func _enter_tree() -> void:
	var existing_sync := get_node_or_null("MultiplayerSynchronizer") as MultiplayerSynchronizer
	if existing_sync != null:
		_configure_sync(existing_sync)

func _configure_sync(target: MultiplayerSynchronizer) -> void:
	if target.replication_config != null and not target.replication_config.get_properties().is_empty():
		sync = target
		return
	target.root_path = NodePath("..")
	target.replication_config = SceneReplicationConfig.new()
	target.replication_config.add_property(NodePath(":position"))
	target.replication_config.add_property(NodePath(":rotation"))
	target.replication_config.add_property(NodePath(":velocity"))
	target.replication_config.add_property(NodePath(":splashed"))
	sync = target

func _ready() -> void:
	# Initialize ignore colliders
	ignore_colliders = {}
	
	# Create audio source
	splash_sound_source = AudioStreamPlayer3D.new()
	add_child(splash_sound_source)
	splash_sound_source.max_distance = 20.0
	splash_sound_source.unit_size = 1.0
	splash_sound_source.volume_db = 0.0
	# Register with PlayAreaEnforcer (if it exists)
	if PlayAreaEnforcer.instance != null:
		PlayAreaEnforcer.add_tracked_object(self)
	
	# Set up network sync
	_setup_sync()
	
	# If we are the server, handle spawn data (if any)

func _exit_tree() -> void:
	if PlayAreaEnforcer.instance != null:
		PlayAreaEnforcer.remove_tracked_object(self)

func _process(delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and not is_multiplayer_authority():
		return
	if splashed:
		return
	
	# Apply gravity
	velocity += Vector3(0, -9.8, 0) * delta
	
	# Sphere cast (simplified to raycast for performance)
	var from = global_position
	var dir = velocity.normalized()
	var distance = velocity.length() * delta
	var query = PhysicsRayQueryParameters3D.create(from, from + dir * distance, 0xFFFFFFFF, [self])
	var result = get_world_3d().direct_space_state.intersect_ray(query)
	
	if result:
		# Hit something
		var collider = result.get("collider")
		if collider != null and ignore_colliders.has(collider.get_instance_id()):
			global_position += velocity * delta
			return
		_last_hit = result
		global_position = result["position"] + result["normal"] * 0.1
		on_splash()
	else:
		# Move and orient
		global_position += velocity * delta
		if velocity.length() > 0:
			look_at(global_position + velocity, Vector3.UP)

# ------------------------------------------------------------------------------
# Public API
# ------------------------------------------------------------------------------
func launch_from(body: Node3D) -> void:
	# Ignore all colliders on the launching body
	ignore_colliders.clear()
	if body == null:
		return
	for child in body.find_children("*", "CollisionObject3D", true, false):
		ignore_colliders[child.get_instance_id()] = true

func launch(source_body: Node3D, p_velocity: Vector3, p_contents: ReagentContents) -> void:
	if source_body != null:
		launch_from(source_body)
	set_spawn_data(p_velocity, p_contents, null)

func set_spawn_data(p_velocity: Vector3, p_contents: ReagentContents, p_genes: KoboldGenes) -> void:
	velocity = p_velocity
	contents = p_contents
	genes = p_genes
	_apply_visuals()
	if multiplayer.has_multiplayer_peer() and is_multiplayer_authority():
		sync_spawn_data.rpc(contents.save(), genes.save() if genes != null else {}, velocity)

func _apply_visuals() -> void:
	var color: Color = contents.get_color()
	if splash_effect:
		splash_effect.modulate = color
	if projectile_blob:
		projectile_blob.material_override = projectile_blob.material_override.duplicate()
		projectile_blob.material_override.albedo_color = color

# ------------------------------------------------------------------------------
# Splash handling
# ------------------------------------------------------------------------------
func on_splash() -> void:
	if splashed:
		return
	_splashed = true
	_splash_handling = true
	_finish_splash()
	_splash_handling = false

func _finish_splash() -> void:
	
	_apply_gpu_decal()
	
	# Toggle visuals
	if splash:
		splash.visible = true
	if projectile:
		projectile.visible = false
	
	# Play sound
	if splash_sound_source and splash_sound:
		var clip := splash_sound.get_clip()
		if clip != null:
			splash_sound_source.stream = clip
			splash_sound_source.volume_db = linear_to_db(splash_sound.volume)
			splash_sound_source.pitch_scale = randf_range(1.0 - splash_sound.pitch_range, 1.0 + splash_sound.pitch_range)
			splash_sound_source.bus = splash_sound.bus
			splash_sound_source.play()
	
	# Network: if we are the authority, send RPC to containers
	if is_multiplayer_authority():
		# Find overlapping containers
		var hit_containers: Array[GenericReagentContainer] = []
		var space_state = get_world_3d().direct_space_state
		var query = PhysicsShapeQueryParameters3D.new()
		query.shape = SphereShape3D.new()
		query.shape.radius = 1.0
		query.transform = global_transform
		query.collision_mask = GameManager.instance.water_spray_hit_mask if GameManager.instance else 1
		query.exclude = ignore_colliders.keys()
		var results = space_state.intersect_shape(query, 32)
		for result in results:
			var collider = result["collider"]
			var container = collider.get_parent().find_child("GenericReagentContainer", true, false)
			if container is GenericReagentContainer:
				hit_containers.append(container)
		
		var per_volume = contents.get_volume() / max(hit_containers.size(), 1)
		for container in hit_containers:
			var spill = contents.spill(per_volume)
			container.rpc_id(0, "add_mix_rpc", spill, get_instance_id(), GenericReagentContainer.InjectType.SPRAY)
	
	# Destroy after a delay (only on authority)
	if is_multiplayer_authority():
		await get_tree().create_timer(5.0).timeout
		queue_free()

func _apply_gpu_decal() -> void:
	if _last_hit.is_empty():
		return
	var surface := _find_decal_surface(_last_hit.get("collider"))
	if surface == null:
		return
	var point: Vector3 = _last_hit.get("position", global_position)
	var normal: Vector3 = _last_hit.get("normal", Vector3.UP)
	if contents.is_cleaning_agent():
		surface.erase_stamp(point, normal, decal_radius, decal_depth)
	else:
		surface.paint_stamp(point, normal, _get_decal_stamp(), decal_radius, decal_depth, contents.get_color())

func _find_decal_surface(node: Node) -> DecalSurfaceGPU:
	var current := node
	while current != null:
		var direct := _find_decal_surface_down(current)
		if direct != null:
			return direct
		current = current.get_parent()
	return null

func _find_decal_surface_down(node: Node) -> DecalSurfaceGPU:
	if node.has_meta("decal_surface_gpu"):
		var surface = node.get_meta("decal_surface_gpu")
		if surface is DecalSurfaceGPU:
			return surface
	for child in node.get_children():
		var nested := _find_decal_surface_down(child)
		if nested != null:
			return nested
	return null

func _get_decal_stamp() -> Texture2D:
	var stamp: Texture2D = null
	if has_meta("decal_stamp"):
		var candidate: Variant = get_meta("decal_stamp")
		if candidate is Texture2D:
			stamp = candidate
	if stamp != null:
		return stamp
	var image := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var distance := Vector2(x, y).distance_to(Vector2(31.5, 31.5)) / 31.5
			var alpha := clampf(1.0 - distance, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha * alpha))
	stamp = ImageTexture.create_from_image(image)
	set_meta("decal_stamp", stamp)
	return stamp

# Networked splash state triggers the same local visual/decal path on clients.
@export var splashed: bool = false:
	set(value):
		if _splashed == value:
			return
		_splashed = value
		if value and is_inside_tree() and not _splash_handling:
			_splash_handling = true
			_finish_splash()
			_splash_handling = false
	get:
		return _splashed

# ------------------------------------------------------------------------------
# Save / Load (JSON)
# ------------------------------------------------------------------------------
func save_to_node(node: Dictionary) -> void:
	node["velocity.x"] = velocity.x
	node["velocity.y"] = velocity.y
	node["velocity.z"] = velocity.z
	node["fluid_contents"] = contents.save()
	node["has_genes"] = genes != null
	if genes:
		node["genes"] = genes.save()
	node["splashed"] = splashed

func load_data(node: Dictionary) -> void:
	velocity = Vector3(
		node.get("velocity.x", 0.0),
		node.get("velocity.y", 0.0),
		node.get("velocity.z", 0.0)
	)
	contents = ReagentContents.new()
	contents.load(node.get("fluid_contents", {}))
	if node.get("has_genes", false):
		genes = KoboldGenes.new()
		genes.load(node.get("genes", {}))
	if node.get("splashed", false) and not splashed:
		on_splash()

# ------------------------------------------------------------------------------
# Network spawn (called by MultiplayerSpawner when spawning on clients)
# ------------------------------------------------------------------------------
func _on_spawned(data: Dictionary) -> void:
	# Data is a dictionary with velocity, contents, genes
	if data.has("velocity"):
		velocity = data["velocity"]
	if data.has("contents"):
		contents = ReagentContents.new()
		contents.load(data["contents"])
	if data.has("genes") and not data["genes"].is_empty():
		genes = KoboldGenes.new()
		genes.load(data["genes"])
	_apply_visuals()

# ------------------------------------------------------------------------------
# RPC methods
# ------------------------------------------------------------------------------
@rpc("authority", "call_remote", "reliable")
func set_splashed_rpc(value: bool) -> void:
	splashed = value

@rpc("authority", "call_remote", "reliable")
func sync_spawn_data(contents_data: Dictionary, genes_data: Dictionary, p_velocity: Vector3) -> void:
	velocity = p_velocity
	contents = ReagentContents.new()
	contents.load(contents_data)
	if not genes_data.is_empty():
		genes = KoboldGenes.new()
		genes.load(genes_data)
	_apply_visuals()
