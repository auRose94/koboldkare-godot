extends Node3D

class_name BreedingMount

# Exported variables
@export var use_sprite: Texture2D
@export var station: AnimationStation
@export var stream: FluidStream

# Internal variables
var container: GenericReagentContainer
var stations: Array[AnimationStation] = []
var constructed: bool = true

func _ready():
	# Create the container
	container = GenericReagentContainer.new()
	container.container_type = GenericReagentContainer.ContainerType.MOUTH
	add_child(container)
	# Connect to change signal
	container.contents_changed.connect(_on_reagent_contents_changed)
	# Setup stations list
	stations.append(station)

func _exit_tree():
	if container:
		container.contents_changed.disconnect(_on_reagent_contents_changed)

func _on_reagent_contents_changed(contents: ReagentContents, inject_type: GenericReagentContainer.InjectType):
	fire_stream()

func fire_stream():
	if stream:
		stream.on_fire(container)

func can_use(kobold: Kobold) -> bool:
	return constructed and kobold.get_energy() > 0 and station.info.user == null

func get_sprite(kobold: Kobold) -> Texture2D:
	return use_sprite

func local_use(kobold: Kobold):
	# In original, this would trigger an animation RPC. Now we call directly.
	if kobold and kobold.has_method("begin_animation"):
		kobold.begin_animation(0)  # station index 0

func get_animation_stations() -> Array[AnimationStation]:
	return stations
