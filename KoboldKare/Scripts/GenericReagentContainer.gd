class_name GenericReagentContainer
extends Node3D

# Enums
enum ContainerType { OPEN_TOP, SEALED, MOUTH }
enum InjectType { INJECT, SPRAY, FLOOD, METABOLIZE, VACUUM }

# Static mix matrix: [inject_type][container_type]
const MIX_MATRIX := [
	[true, true, true],   # Inject
	[true, false, true],  # Spray
	[true, false, false], # Flood
	[true, true, true],   # Metabolize
	[true, true, true],   # Vacuum
]

# Signals
signal contents_changed(contents: ReagentContents, inject_type: InjectType)
signal filled(contents: ReagentContents, inject_type: InjectType)
signal emptied(contents: ReagentContents, inject_type: InjectType)

# Static callback lists (replaces static events)
static var _container_filled_callbacks: Array[Callable] = []
static var _container_inflated_callbacks: Array[Callable] = []

## InspectorReagent class
class InspectorReagent:
	var reagent: Resource
	var volume: float

# Exported variables
@export var starting_max_volume: float = INF
@export var container_type: ContainerType = ContainerType.OPEN_TOP
@export var starting_reagents: Array = []

# Private
var contents: ReagentContents
var _filled := false
var _emptied := false

# Gene holder (simplified)
var _genes: Resource = null

func _ready() -> void:
	contents = ReagentContents.new(starting_max_volume)
	for reagent in starting_reagents:
		add_mix_reagent(reagent.reagent, reagent.volume, InjectType.INJECT)
	_filled = is_full()
	_emptied = is_empty()

# ----- Properties -----
func volume() -> float:
	return contents.get_volume()

func max_volume() -> float:
	return contents.get_max_volume()

func set_max_volume(value: float) -> void:
	contents.set_max_volume(value)
	_on_reagent_contents_changed(InjectType.METABOLIZE)

func get_color() -> Color:
	return contents.get_color()

func is_full() -> bool:
	return is_equal_approx(volume(), max_volume())

func is_empty() -> bool:
	return is_equal_approx(volume(), 0.0)

func is_cleaning_agent() -> bool:
	return contents.is_cleaning_agent()

func get_volume_of(reagent) -> float:
	return contents.get_volume_of(ReagentDatabase.get_id(reagent))

func get_volume_of_id(id: int) -> float:
	return contents.get_volume_of(id)

func get_contents() -> ReagentContents:
	return contents

# ----- Public methods -----
func spill(spill_volume: float) -> ReagentContents:
	var spill_contents := contents.spill(spill_volume)
	_on_reagent_contents_changed(InjectType.VACUUM)
	return spill_contents

func add_mix(incoming: ReagentContents, inject_type: InjectType) -> bool:
	if not is_container_authority():
		return false
	if not is_mixable(container_type, inject_type):
		return false
	contents.add_mix_from(incoming, self)  # `self` enables ReactionsDatabase
	_on_reagent_contents_changed(inject_type)
	return true

func add_mix_reagent(reagent: Resource, volume_to_add: float, inject_type: InjectType) -> bool:
	if not is_container_authority():
		return false
	if not is_mixable(container_type, inject_type):
		return false
	contents.add_mix(reagent.get_id(), volume_to_add, self)
	_on_reagent_contents_changed(inject_type)
	return true

func transfer_mix(injector: GenericReagentContainer, amount: float, inject_type: InjectType) -> void:
	if not is_container_authority():
		return
	if not is_mixable(container_type, inject_type):
		return
	var spill := injector.spill(amount)
	add_mix(spill, inject_type)
	set_genes(injector.get_genes())

func peek() -> ReagentContents:
	# C# Peek() => new ReagentContents(GetContents()) — a copy, not the live one.
	var copy := ReagentContents.new()
	copy.copy_from(contents)
	return copy

func metabolize(delta_time: float) -> ReagentContents:
	return contents.metabolize(delta_time)

func override_reagent(reagent, volume: float) -> void:
	contents.override_reagent(ReagentDatabase.get_id(reagent), volume)

func refill_to_full_with_default_contents() -> void:
	if starting_reagents.is_empty():
		return
	for item in starting_reagents:
		add_mix_reagent(item.reagent, item.volume, InjectType.SPRAY)

func get_worth() -> float:
	return contents.get_value()

# ----- Networking (Godot MultiplayerAPI) -----
@rpc("any_peer", "call_remote", "reliable")
func add_mix_rpc(serialized_contents: Dictionary, gene_view_id: int, inject_type: int) -> void:
	var incoming := ReagentContents.new()
	incoming.load(serialized_contents)
	# Try to get the gene holder from the view id
	var view := instance_from_id(gene_view_id) if gene_view_id != 0 else null
	if view and view.has_method("get_genes"):
		set_genes(view.get_genes())
	contents.add_mix_from(incoming)
	_on_reagent_contents_changed(inject_type as InjectType)

@rpc("authority", "call_remote", "reliable")
func force_mix_rpc(contents_data: Dictionary, gene_view_id: int, inject_type: int) -> void:
	var incoming := ReagentContents.new()
	incoming.load(contents_data)
	var view := instance_from_id(gene_view_id) if gene_view_id != 0 else null
	if view and view.has_method("get_genes"):
		set_genes(view.get_genes())
	set_max_volume(maxf(contents.get_volume() + incoming.get_volume(), max_volume()))
	# C#: a kobold being force-fed grows its bellySize gene to match.
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor.has_method("set_genes") and ancestor.has_method("get_genes"):
			var g = ancestor.get_genes()
			if g != null and g.has_method("with"):
				ancestor.set_genes(g.with({"belly_size": max_volume()}))
			break
		ancestor = ancestor.get_parent()
	contents.add_mix_from(incoming, self)
	_on_reagent_contents_changed(inject_type as InjectType)
	# Emit static container_inflated
	for cb in _container_inflated_callbacks:
		cb.call(self)

func _on_reagent_contents_changed(inject_type: InjectType) -> void:
	if not _filled and is_full():
		_filled = true
		filled.emit(contents, inject_type)
		for cb in _container_filled_callbacks:
			cb.call(self)
	contents_changed.emit(contents, inject_type)
	if not _emptied and is_empty():
		_emptied = true
		emptied.emit(contents, inject_type)
		set_genes(null)
	_filled = is_full()
	_emptied = is_empty()
	# If we are the server, broadcast changes
	if is_container_authority():
		rpc("_sync_contents", contents.save())

@rpc("authority", "call_remote", "reliable")
func _sync_contents(data: Dictionary) -> void:
	contents.load(data)
	_on_reagent_contents_changed(InjectType.METABOLIZE)

func is_container_authority() -> bool:
	return multiplayer.is_server() if is_inside_tree() else true

# ----- Helper functions -----
static func is_mixable(container: ContainerType, injection: InjectType) -> bool:
	return MIX_MATRIX[injection][container]

func set_genes(genes) -> void:
	_genes = genes

func get_genes():
	return _genes

func _on_validate() -> void:
	if starting_reagents.is_empty():
		return
	var total_volume := 0.0
	for reagent in starting_reagents:
		total_volume += reagent.volume
	starting_max_volume = maxf(starting_max_volume, total_volume)

func _to_string() -> String:
	return "[GenericReagentContainer %.2f]" % contents.get_volume()

# ----- Static event registration -----
static func add_container_filled_callback(callback: Callable) -> void:
	_container_filled_callbacks.append(callback)

static func remove_container_filled_callback(callback: Callable) -> void:
	_container_filled_callbacks.erase(callback)

static func add_container_inflated_callback(callback: Callable) -> void:
	_container_inflated_callbacks.append(callback)

static func remove_container_inflated_callback(callback: Callable) -> void:
	_container_inflated_callbacks.erase(callback)