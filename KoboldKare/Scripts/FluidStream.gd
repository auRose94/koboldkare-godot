extends Node3D
class_name FluidStream

# FluidStream - Ported from Unity C# script
# Simplified for Godot 4, single-player, no networking

class FluidParticle:
	var position: Vector3
	var last_position: Vector3
	var decal_applied := false
	
	func interp_position() -> Vector3:
		# Extrapolation based on time since last physics update
		var time_since_last_update = Time.get_ticks_msec() / 1000.0 - Engine.get_physics_frames() * 0.0166667
		return position.lerp(position + (position - last_position), time_since_last_update / 0.0166667)

# Simplified (renamed to avoid hiding global class)
class FluidContainer:
	var contents: Dictionary = {}

# Simplified (renamed to avoid hiding global class)
class FluidContents:
	var contents: Dictionary = {}

# Simplified (renamed to avoid hiding global class)
class FluidSpline:
	var points: Array[Vector3] = []
	func add_point(p: Vector3):
		points.append(p)
	func get_point(t: float) -> Vector3:
		if points.size() < 2:
			return Vector3.ZERO
		# Simple Catmull-Rom interpolation (simplified)
		var i = int(t * (points.size() - 1))
		var f = t * (points.size() - 1) - i
		var p0 = points[max(i - 1, 0)]
		var p1 = points[i]
		var p2 = points[min(i + 1, points.size() - 1)]
		var p3 = points[min(i + 2, points.size() - 1)]
		return 0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f * f * f)

# Exported variables (serialized fields)
@export var fluid_length: float = 4.0
@export var decal_projector: Material
@export var decal_projector_subtractive: Material
@export var splatter: GPUParticles3D
@export var splatter_sounds: AudioStream
@export var water_spray_sound: AudioStream
@export var water_radius_collision: float = 0.25
@export var body: RigidBody3D
@export var decal_radius: float = 0.18
@export var decal_depth: float = 0.5
@export var decal_stamp: Texture2D

# Private variables
var container: GenericReagentContainer
var midair_contents: ReagentContents
var start_clip: float = 0.0
var end_clip: float = 0.0
var points: Array[Vector3] = []
const VELOCITY: float = 0.1
var firing: bool = false
var coroutine_running: bool = false
var wait_time: float = 0.2
var raycast_hits: Array = []
var colliders: Array = []
var block: Material
var counter: int = 0
var particles: Array[FluidParticle] = []
var particle_coroutine_running: bool = false
var path: CatmullSpline
var audio_source: AudioStreamPlayer3D
var water_hit_source: AudioStreamPlayer3D

func _ready():
	path = CatmullSpline.new()
	points = []
	midair_contents = ReagentContents.new()
	particles = []
	wait_time = 0.2
	
	# Enable renderers (if any)
	for child in get_children():
		if child is MeshInstance3D:
			child.visible = true
	
	# Setup audio sources
	if audio_source == null:
		audio_source = AudioStreamPlayer3D.new()
		add_child(audio_source)
		audio_source.max_distance = 10.0
		audio_source.unit_size = 0.2
		audio_source.attenuation_model = 1
		pass  # loop is on AudioStream, not AudioStreamPlayer3D
	audio_source.stream = water_spray_sound
	audio_source.playing = false
	
	if water_hit_source == null:
		water_hit_source = AudioStreamPlayer3D.new()
		add_child(water_hit_source)
		water_hit_source.max_distance = 10.0
		water_hit_source.volume_db = 0.2
		water_hit_source.attenuation_model = 1
		pass  # loop is on AudioStream, not AudioStreamPlayer3D
	water_hit_source.playing = false
	if decal_stamp == null:
		decal_stamp = _create_default_stamp()

func _physics_process(delta: float) -> void:
	if firing:
		# Update particle positions
		for particle in particles:
			particle.last_position = particle.position
			particle.position += Vector3(0, -VELOCITY * delta, 0)  # Simplified gravity
		
		# Check collisions and spawn splatter
		_check_collisions()
		
		# Update spline path
		if points.size() > 0:
			path.points = points

func OnFire(source: GenericReagentContainer) -> void:
	container = source
	firing = true
	if not particle_coroutine_running:
		particle_coroutine_running = true
		_fire_particles()
	if not coroutine_running:
		coroutine_running = true
		_start_fire_loop()

func _fire_particles() -> void:
	while firing:
		# Spawn a new particle at the start point
		var particle = FluidParticle.new()
		particle.position = global_position
		particle.last_position = global_position
		particles.append(particle)
		
		# Limit particle count
		if particles.size() > 100:
			particles.pop_front()
		
		await get_tree().create_timer(wait_time).timeout
	particle_coroutine_running = false

func _start_fire_loop() -> void:
	while firing:
		# Update spline points based on particles
		points.clear()
		for particle in particles:
			points.append(particle.position)
		
		# Update material properties
		if block == null:
			block = ShaderMaterial.new()
		# Set shader parameters (simplified)
		# block.set_shader_parameter("_StartClip", start_clip)
		# block.set_shader_parameter("_EndClip", end_clip)
		# block.set_shader_parameter("_Color", Color.WHITE)
		# block.set_shader_parameter("_FluidColor", Color.WHITE)
		
		await get_tree().create_timer(0.1).timeout
	coroutine_running = false

func _check_collisions() -> void:
	var space_state = get_world_3d().direct_space_state
	for particle in particles:
		var query = PhysicsRayQueryParameters3D.create(particle.last_position, particle.position)
		var result = space_state.intersect_ray(query)
		if result:
			# Hit something, spawn splatter
			if splatter:
				splatter.global_position = result.position
				splatter.emitting = true
			if water_hit_source and splatter_sounds:
				water_hit_source.stream = splatter_sounds
				water_hit_source.play()
			# Remove particle or stop
			particle.position = result.position
			particle.last_position = result.position
			if not particle.decal_applied:
				_apply_decal(result, particle)
				particle.decal_applied = true

func _apply_decal(result: Dictionary, particle: FluidParticle) -> void:
	var surface = _find_decal_surface(result.get("collider"))
	if surface == null:
		return
	var hit_color := midair_contents.get_color() if midair_contents != null else Color.WHITE
	if container != null:
		hit_color = container.get_color()
	var hit_normal: Vector3 = result.get("normal", Vector3.UP)
	if hit_normal.length_squared() < 0.001:
		hit_normal = (particle.last_position - particle.position).normalized()
	if container != null and container.is_cleaning_agent():
		surface.erase_stamp(result.position, hit_normal, decal_radius, decal_depth)
	else:
		surface.paint_stamp(result.position, hit_normal, decal_stamp, decal_radius, decal_depth, hit_color)

func _find_decal_surface(node: Node) -> DecalSurfaceGPU:
	var current := node
	while current != null:
		if current.has_meta("decal_surface_gpu"):
			var surface = current.get_meta("decal_surface_gpu")
			if surface is DecalSurfaceGPU:
				return surface
		for child in current.get_children():
			var nested := _find_decal_surface_down(child)
			if nested != null:
				return nested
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

func _create_default_stamp() -> Texture2D:
	var image := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var distance := Vector2(x, y).distance_to(Vector2(31.5, 31.5)) / 31.5
			var alpha := clampf(1.0 - distance, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha * alpha))
	return ImageTexture.create_from_image(image)

# Placeholder for CatmullDeformer functionality
func get_target_renderers() -> Array:
	var renderers: Array = []
	for child in get_children():
		if child is MeshInstance3D:
			renderers.append(child)
	return renderers

# Placeholder for ISavable
func save_data() -> Dictionary:
	return {}

func load_data(data: Dictionary) -> void:
	pass
