extends Node3D

# MilkingTable - A machine that milks kobolds.
# Ported from Unity C# to Godot 4 GDScript.

@export var milking_sprite: Texture2D
@export var stations: Array[Node3D] = []
@export var stream: Node3D  # FluidStream node

var _read_only_stations: Array[Node3D]
var _container: Node  # GenericReagentContainer (simplified)
var _constructed: bool = true
var _milking_cancelled: bool = false

func _ready():
	_read_only_stations = stations.duplicate()
	# Create a simple container node (or use an existing one)
	_container = Node.new()
	add_child(_container)
	# Connect to the container's changed signal (if it has one)
	if _container.has_signal("changed"):
		_container.connect("changed", Callable(self, "_on_reagent_container_changed"))

func _on_reagent_container_changed(_contents, _inject_type):
	if stream:
		stream.call("on_fire", _container)

func get_sprite(_kobold: Node3D) -> Texture2D:
	return milking_sprite

func can_use(kobold: Node3D) -> bool:
	if kobold.get_energy() < 1.0 or not _constructed:
		return false
	for station in stations:
		if station.info.user == null:
			return true
	return false

func local_use(kobold: Node3D) -> void:
	for i in range(stations.size()):
		if stations[i].info.user == null:
			# In single-player, call the animation start directly
			kobold.begin_animation_rpc(i)
			break
	# Call base use (if any)
	use()

func use() -> void:
	_milking_cancelled = false
	_wait_then_milk()

func _wait_then_milk() -> void:
	await get_tree().create_timer(6.0).timeout
	if _milking_cancelled:
		return
	# Validate that we have two characters with energy that have been animating for 5 seconds
	for station in stations:
		if station.info.user == null or station.info.user.get_energy() <= 0:
			return
	# Consume their energy!
	for station in stations:
		if not station.info.user.try_consume_energy(1):
			return
	# Trigger milk routine on the first user
	stations[0].info.user.milk_routine()

func get_animation_stations() -> Array[Node3D]:
	return _read_only_stations

# Helper methods to match the original interface
func _get_constructed() -> bool:
	return _constructed

func _set_constructed(value: bool) -> void:
	_constructed = value
