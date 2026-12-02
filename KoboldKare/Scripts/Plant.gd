extends Node3D
class_name Plant

signal switched

# Static listener list (C# `public static event PlantedAction planted;`)
static var _planted_listeners: Array[Callable] = []
# Legacy single-callable hook, kept for compatibility.
static var planted_callable: Callable

static func add_planted_listener(action: Callable) -> void:
	if action not in _planted_listeners:
		_planted_listeners.append(action)

static func remove_planted_listener(action: Callable) -> void:
	_planted_listeners.erase(action)

# Exports
@export var plant: ScriptablePlant
@export var darkened_color: Color = Color(0.2, 0.2, 0.2)

# References (set in scene)
@onready var container: GenericReagentContainer = $GenericReagentContainer
@onready var effect: GPUParticles3D = $Effect
@onready var watered_effect: GPUParticles3D = $WateredEffect
@onready var display: Node3D = $Display
@onready var audio_source: AudioStreamPlayer3D = $AudioSource

# Genes
var genes: KoboldGenes

# State
var growing: bool = false
var _growing_routine: bool = false
func _switch_to(new_plant: ScriptablePlant):
	if plant == new_plant:
		return
	plant = new_plant
	# Undarken materials
	for mesh_instance in _get_all_mesh_instances(display):
		var mat = mesh_instance.get_active_material(0)
		if mat:
			if mat.has_shader_parameter("_Color"):
				mat.set_shader_parameter("_Color", Color.WHITE)
			if mat.has_shader_parameter("_BaseColor"):
				mat.set_shader_parameter("_BaseColor", Color.WHITE)
	watered_effect.stop()
	# Replace display
	if display:
		display.queue_free()
	if new_plant.display_scene:
		display = new_plant.display_scene.instantiate()
		add_child(display)
		_apply_genes_to_materials()
	switched.emit()
	if plant.possible_next_generations.is_empty():
		_start_growing()
var _darkening_coroutine: bool = false

const BRIGHTNESS_CONTRAST_SATURATION = "_HueBrightnessContrastSaturation"

# -----------------------------------------------------------------------------
# Lifecycle
# -----------------------------------------------------------------------------
func _ready():
	if container:
		container.filled.connect(_on_filled)
	if plant and plant.display_scene:
		_setup_display()
	if not genes:
		genes = KoboldGenes.new()
		genes.randomize("Kobold")
	_apply_genes_to_materials()
	# Emit planted event
	if planted_callable.is_valid():
		planted_callable.call(self, plant)
	for cb in _planted_listeners.duplicate():
		cb.call(self, plant)

func _exit_tree():
	if container:
		container.filled.disconnect(_on_filled)

# -----------------------------------------------------------------------------
# Display and material handling
# -----------------------------------------------------------------------------
func _setup_display():
	if display:
		display.queue_free()
	if plant and plant.display_scene:
		display = plant.display_scene.instantiate()
		add_child(display)
		_apply_genes_to_materials()

func _apply_genes_to_materials():
	if not display:
		return
	var hbcs = Vector4(genes.hue / 255.0, genes.brightness / 255.0, 0.5, genes.saturation / 255.0)
	for mesh_instance in _get_all_mesh_instances(display):
		for material in mesh_instance.get_active_materials():
			if material:
				material.set_shader_parameter(BRIGHTNESS_CONTRAST_SATURATION, hbcs)

func _get_all_mesh_instances(node: Node) -> Array:
	var result = []
	if node is MeshInstance3D:
		result.append(node)
	for child in node.get_children():
		result.append_array(_get_all_mesh_instances(child))
	return result

# -----------------------------------------------------------------------------
# Watering / growth
# -----------------------------------------------------------------------------
func _on_filled(_contents, _inject_type):
	if plant.possible_next_generations.is_empty():
		return
	# Trigger water effects
	for mesh_instance in _get_all_mesh_instances(display):
		var mat = mesh_instance.get_active_material(0)
		if mat:
			mat.set_shader_parameter("_BounceAmount", 1.0)
			_darken_material(mat)
	watered_effect.restart()
	watered_effect.emitting = true
	audio_source.play()
	effect.visible = false
	effect.visible = true
	# Restart growth timer
	_stop_growing()
	_start_growing()

func _darken_material(mat: Material):
	if _darkening_coroutine:
		return
	_darkening_coroutine = true
	var start_time = Time.get_ticks_msec() / 1000.0
	var duration = 1.0
	var original_color = Color.WHITE
	while Time.get_ticks_msec() / 1000.0 < start_time + duration:
		var t = (Time.get_ticks_msec() / 1000.0 - start_time) / duration
		var color = original_color.lerp(darkened_color, t)
		if mat.has_shader_parameter("_Color"):
			mat.set_shader_parameter("_Color", color)
		if mat.has_shader_parameter("_BaseColor"):
			mat.set_shader_parameter("_BaseColor", color)
		await get_tree().process_frame
	_darkening_coroutine = false

func _start_growing():
	if _growing_routine:
		return
	_growing_routine = true
	growing = true
	await get_tree().create_timer(30.0).timeout
	if not growing:
		_growing_routine = false
		return
	if plant.possible_next_generations.is_empty():
		queue_free()
		_growing_routine = false
		return
	var next_plant = plant.possible_next_generations[randi() % plant.possible_next_generations.size()]
	_switch_to(next_plant)
	_growing_routine = false

func _stop_growing():
	_growing_routine = false
	growing = false

# -----------------------------------------------------------------------------
# Plant switching and produce
func _undarken_materials():
	if not display:
		return
	for mesh_instance in _get_all_mesh_instances(display):
		var mat = mesh_instance.get_active_material(0)
		if mat:
			if mat.has_shader_parameter("_Color"):
				mat.set_shader_parameter("_Color", Color.WHITE)
			if mat.has_shader_parameter("_BaseColor"):
				mat.set_shader_parameter("_BaseColor", Color.WHITE)

func _spawn_produce():
	for produce in plant.produces:
		var spawn_count = randi_range(produce.min_produce, produce.max_produce)
		for i in range(spawn_count):
			var scene = produce.prefab
			if scene:
				var instance = scene.instantiate()
				get_parent().add_child(instance)
				instance.global_position = global_position + Vector3.UP + Vector3(
					randf_range(-0.5, 0.5),
					randf_range(-0.5, 0.5),
					randf_range(-0.5, 0.5)
				) * 0.5
				# If the produced object needs genes, we could pass them here

# -----------------------------------------------------------------------------
# Gene handling
# -----------------------------------------------------------------------------
func set_genes(new_genes: KoboldGenes):
	genes = new_genes
	_apply_genes_to_materials()

func get_genes() -> KoboldGenes:
	return genes

# -----------------------------------------------------------------------------
# Save / Load
# -----------------------------------------------------------------------------
func save() -> Dictionary:
	var data = {}
	data["plantID"] = PlantDatabase.get_id(plant)
	data["position.x"] = global_position.x
	data["position.y"] = global_position.y
	data["position.z"] = global_position.z
	if genes:
		data["genes"] = genes.save()
	data["growing"] = growing
	return data

func load_data(data: Dictionary):
	if data.has("plant"):
		var plant_id = int(data["plant"])
		var matched = PlantDatabase.try_get_asset(plant_id)
		if matched:
			_switch_to(matched)
		else:
			push_error("Failed to find plant with ID " + str(plant_id))
	var x = data.get("position.x", 0.0)
	var y = data.get("position.y", 0.0)
	var z = data.get("position.z", 0.0)
	global_position = Vector3(x, y, z)
	if data.has("genes"):
		var loaded_genes = KoboldGenes.new()
		loaded_genes.load(data["genes"])
		set_genes(loaded_genes)
	if data.get("growing", false):
		_start_growing()

# -----------------------------------------------------------------------------
# Static Plant Database (simplified)
# -----------------------------------------------------------------------------
static var _plant_database: Dictionary = {}

static func register_plant(id: int, plant: ScriptablePlant):
	_plant_database[id] = plant

static func get_id(plant: ScriptablePlant) -> int:
	for id in _plant_database:
		if _plant_database[id] == plant:
			return id
	return -1

static func try_get_asset(id: int) -> ScriptablePlant:
	return _plant_database.get(id, null)

# -----------------------------------------------------------------------------
# Placeholder classes (should be defined elsewhere, but included for completeness)
# -----------------------------------------------------------------------------
class PlantScriptablePlant:
	var display_scene: PackedScene
	var possible_next_generations: Array = []
	var produces: Array = [] # each element: {min_produce: int, max_produce: int, prefab: PackedScene}

class PlantGenes:
	var hue: int = 0
	var brightness: int = 0
	var saturation: int = 0
	var species: String = "Kobold"

	func randomize(species_name: String):
		hue = randi_range(0, 255)
		brightness = randi_range(0, 255)
		saturation = randi_range(0, 255)
		species = species_name

	func save() -> Dictionary:
		return {
			"hue": hue,
			"brightness": brightness,
			"saturation": saturation,
			"species": species
		}

	func load(data: Dictionary):
		hue = int(data.get("hue", 0))
		brightness = int(data.get("brightness", 0))
		saturation = int(data.get("saturation", 0))
		species = data.get("species", "Kobold")

class PlantContainer:
	signal filled(contents, inject_type)