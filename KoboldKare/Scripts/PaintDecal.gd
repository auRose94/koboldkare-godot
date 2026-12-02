extends Node
## PaintDecal.gd - Ported from Unity PaintDecal.cs
## Manages decal painting on surfaces. Handles memory budgeting,
## texture rendering, and dilation for the decal system.
## In Godot, uses Decal nodes with a custom renderer pool.

class_name PaintDecal

## Maximum memory budget for decal textures (in MB)
@export var memory_budget_mb: int = 2048

## Texture resolution per meter of world space
@export var texels_per_meter: int = 512

## Whether to apply dilation to decals
@export var dilate: bool = true

## Dilation shader path
@export var dilation_shader_path: String = ""

## Dilation material path
@export var dilation_material_path: String = ""

## Maximum number of colliders to cache
const MAX_COLLIDERS: int = 32

## Cached colliders for decal placement
var colliders: Array[Node] = []

## Static renderers to cache
var static_renderers: Array[Node] = []

## Temporary renderers
var static_temp_renderers: Array[Node] = []

## Active decals
var active_decals: Array[Decal] = []

## Decal texture pool for reuse
var decal_texture_pool: Array[ImageTexture] = []

## Current memory usage
var current_memory_mb: float = 0.0

## Whether the system is initialized
var is_initialized: bool = false

## Signal emitted when a decal is painted
signal decal_painted(decal: Decal, position: Vector3, normal: Vector3)

## Signal emitted when a decal is removed
signal decal_removed(decal: Decal)

func _ready() -> void:
	initialize()

## Initialize the decal system
func initialize() -> void:
	is_initialized = true
	current_memory_mb = 0.0
	# Pre-allocate texture pool
	_preallocate_texture_pool()
	print("[PaintDecal] Initialized with %.0f MB budget" % memory_budget_mb)

## Pre-allocate texture pool based on memory budget
func _preallocate_texture_pool() -> void:
	# Each texture is approximately: texels_per_meter^2 * 4 bytes (RGBA)
	var texture_size_bytes: int = texels_per_meter * texels_per_meter * 4
	var num_textures: int = (memory_budget_mb * 1024 * 1024) / texture_size_bytes
	num_textures = clampi(num_textures, 0, 64)
	
	for i in range(num_textures):
		var image: Image = Image.create(texels_per_meter, texels_per_meter, false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))  # Transparent
		var texture: ImageTexture = ImageTexture.create_from_image(image)
		decal_texture_pool.append(texture)
		current_memory_mb += texture_size_bytes / (1024.0 * 1024.0)

## Paint a decal at the given position and normal
func paint_decal(position: Vector3, normal: Vector3, texture: ImageTexture = null, color: Color = Color(1, 1, 1, 1), size: Vector3 = Vector3(1, 1, 1)) -> Decal:
	if not is_initialized:
		initialize()
	
	# Find or create a decal node
	var decal: Decal = _get_or_create_decal()
	if decal == null:
		push_warning("[PaintDecal] Failed to create decal, memory budget exceeded")
		return null
	
	# Configure the decal
	decal.position = position
	decal.forward = -normal
	decal.size = size
	decal.color = color
	
	# Set texture
	if texture != null:
		decal.albedo_texture = texture
	elif not decal_texture_pool.is_empty():
		decal.albedo_texture = decal_texture_pool[0]
	
	# Apply dilation if enabled
	if dilate:
		_apply_dilation(decal)
	
	active_decals.append(decal)
	decal_painted.emit(decal, position, normal)
	
	return decal

## Get or create a decal node (from pool or new)
func _get_or_create_decal() -> Decal:
	# Check memory budget
	var texture_size: int = texels_per_meter * texels_per_meter * 4
	if current_memory_mb + texture_size / (1024.0 * 1024.0) > memory_budget_mb:
		# Evict oldest decal
		_evict_oldest_decal()
	
	# Create new decal
	var decal: Decal = Decal.new()
	decal.cull_mask = 0xFFFFFFFF  # Render all layers
	decal.depth_write_enabled = false
	decal.priority = 0
	return decal

## Apply dilation effect to a decal
func _apply_dilation(decal: Decal) -> void:
	# In Godot, dilation would be handled via a custom shader material
	# For now, set up the dilation material if available
	if not dilation_material_path.is_empty():
		var mat: Material = load(dilation_material_path)
		if mat != null:
			decal.material = mat

## Evict the oldest decal to free memory
func _evict_oldest_decal() -> void:
	if active_decals.is_empty():
		return
	
	var oldest: Decal = active_decals.pop_front()
	if oldest.is_valid():
		decal_removed.emit(oldest)
		oldest.queue_free()
	
	# Update memory count
	if not decal_texture_pool.is_empty():
		current_memory_mb -= texels_per_meter * texels_per_meter * 4 / (1024.0 * 1024.0)

## Remove all active decals
func clear_all() -> void:
	for decal in active_decals:
		if decal.is_valid():
			decal_removed.emit(decal)
			decal.queue_free()
	active_decals.clear()
	current_memory_mb = 0.0

## Get the number of active decals
func get_active_decal_count() -> int:
	return active_decals.size()

## Get current memory usage in MB
func get_memory_usage_mb() -> float:
	return current_memory_mb

## Set a collider for decal placement targeting
func set_collider(index: int, collider: Node) -> void:
	if index >= 0 and index < MAX_COLLIDERS:
		while colliders.size() <= index:
			colliders.append(null)
		colliders[index] = collider
