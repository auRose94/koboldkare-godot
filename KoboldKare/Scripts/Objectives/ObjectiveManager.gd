extends Node
class_name ObjectiveManager

# Static instance
static var instance: ObjectiveManager

# Network synchronization
@export var star_explosion_scene: PackedScene

# Objectives list (should be loaded from resources or mods)
var objectives: Array[DragonMailObjective] = []
var current_objective: DragonMailObjective = null
var current_objective_index: int = 0
var stars: int = 0
var advance_instances: Array[String] = []
var _applying_network_state := false

# Signals
signal objective_changed(new_objective: DragonMailObjective)
signal objective_swapped(new_objective: DragonMailObjective)
signal objective_updated(objective: DragonMailObjective)

# RPC method to advance objective and spawn star explosion
@rpc("any_peer", "call_local", "reliable")
func advance_objective(position: Vector3) -> void:
	if not multiplayer.is_server():
		return
	# Spawn star explosion on all peers
	_spawn_star_explosion(position)
	# Advance the current objective
	if current_objective != null:
		current_objective.advance(position)

func _spawn_star_explosion(position: Vector3) -> void:
	if star_explosion_scene:
		var explosion = star_explosion_scene.instantiate()
		get_tree().root.add_child(explosion)
		explosion.global_position = position
		# Destroy after 5 seconds
		get_tree().create_timer(5.0).timeout.connect(func(): explosion.queue_free())

func _ready() -> void:
	if instance == null or instance == self:
		instance = self
		advance_instances = []
		# Load objectives from mods folder (simplified)
		_load_objectives_from_mods()
		# Initialize current objective
		_switch_to_objective(null)
	else:
		queue_free()

func _exit_tree() -> void:
	if instance == self:
		instance = null

func _load_objectives_from_mods() -> void:
	# Scan mods/ directory for .tres or .res files that are DragonMailObjective
	var mods_dir = "res://mods"
	if DirAccess.dir_exists_absolute(mods_dir):
		var dir = DirAccess.open(mods_dir)
		if dir:
			dir.list_dir_begin()
			var file_name = dir.get_next()
			while file_name != "":
				if not dir.current_is_dir() and file_name.ends_with(".tres"):
					var resource = load(mods_dir + "/" + file_name)
					if resource is DragonMailObjective:
						objectives.append(resource)
				file_name = dir.get_next()
			dir.list_dir_end()

# Static methods (mirroring original)
static func get_stars() -> int:
	return instance.stars if instance != null else 0

static func give_stars(count: int) -> void:
	if instance != null and instance.is_multiplayer_authority():
		instance.stars += count
		instance.objective_changed.emit(null)
		instance._broadcast_state()

static func has_mail() -> bool:
	return instance.current_objective == null and instance.current_objective_index < instance.objectives.size()

static func get_mail() -> void:
	instance._switch_to_objective(
		instance.objectives[instance.current_objective_index] if instance.current_objective_index < instance.objectives.size() else null
	)

static func network_advance(position: Vector3, advance_instance: String) -> void:
	if not instance.is_multiplayer_authority() or instance.advance_instances.has(advance_instance):
		return
	instance.advance_instances.append(advance_instance)
	instance.rpc("advance_objective", position)

static func add_objective_swapped_listener(action: Callable) -> void:
	instance.objective_changed.connect(action)

static func remove_objective_swapped_listener(action: Callable) -> void:
	instance.objective_changed.disconnect(action)

static func add_objective_updated_listener(action: Callable) -> void:
	instance.objective_updated.connect(action)

static func remove_objective_updated_listener(action: Callable) -> void:
	instance.objective_updated.disconnect(action)

static func get_current_objective() -> DragonMailObjective:
	return instance.current_objective

static func skip_objective() -> void:
	if instance.is_multiplayer_authority():
		instance._on_objective_complete(instance.current_objective)
		instance._switch_to_objective(
			instance.objectives[instance.current_objective_index] if instance.current_objective_index < instance.objectives.size() else null
		)

# Private methods
func _on_objective_complete(objective: DragonMailObjective) -> void:
	advance_instances.clear()
	current_objective_index += 1
	if objective.auto_advance:
		_switch_to_objective(objectives[current_objective_index])
	else:
		stars += 1
		_switch_to_objective(null)

func _on_objective_updated(objective: DragonMailObjective) -> void:
	objective_updated.emit(objective)

func _switch_to_objective(new_objective: DragonMailObjective) -> void:
	if new_objective == current_objective:
		return
	if current_objective != null:
		current_objective.unregister()
		current_objective.completed.disconnect(_on_objective_complete)
		current_objective.updated.disconnect(_on_objective_updated)
	current_objective = new_objective
	if current_objective != null:
		if is_multiplayer_authority():
			current_objective.register()
		current_objective.completed.connect(_on_objective_complete)
		current_objective.updated.connect(_on_objective_updated)
	objective_changed.emit(current_objective)
	# Sync state to all peers
	if not _applying_network_state:
		_broadcast_state()

func _broadcast_state() -> void:
	if multiplayer.has_multiplayer_peer() and is_multiplayer_authority():
		_sync_state.rpc(stars, current_objective_index, current_objective != null)

@rpc("authority", "call_remote", "reliable")
func _sync_state(sync_stars: int, sync_index: int, has_objective: bool) -> void:
	stars = sync_stars
	current_objective_index = clampi(sync_index, 0, objectives.size())
	_applying_network_state = true
	if has_objective and current_objective_index < objectives.size():
		_switch_to_objective(objectives[current_objective_index])
	else:
		_switch_to_objective(null)
	_applying_network_state = false

func save() -> Dictionary:
	var data = {}
	data["stars"] = stars
	data["has_objective"] = current_objective != null
	data["current_objective_index"] = current_objective_index
	if current_objective != null:
		data["objective_data"] = {}
	return data

func load(data: Dictionary) -> void:
	stars = data.get("stars", 0)
	var has_objective = data.get("has_objective", false)
	current_objective_index = data.get("current_objective_index", 0)
	_switch_to_objective(objectives[current_objective_index] if has_objective else null)
	if has_objective:
		objectives[current_objective_index].load(data.get("current_objective_data", {}))

func _on_multiplayer_authority_changed() -> void:
	if current_objective != null:
		_switch_to_objective(current_objective)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if instance == self:
			instance = null
