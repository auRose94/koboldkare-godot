extends Node3D
class_name GenericFluidVolume

# GenericFluidVolume — ported from Unity GenericFluidVolume.cs to Godot 4.
# A spatial fluid volume that bridges GenericReagentContainer with the physics
# world. Objects dipped into it get filled from the volume (Flood injection),
# and the volume can be drained. Visual feedback drives renderer materials.

# ----- Signals (C# UnityEvents drainStart / drainEnd) -----
signal drain_started(volume: GenericFluidVolume)
signal drain_ended(volume: GenericFluidVolume)
signal object_submerged(node: Node3D)
signal object_removed(node: Node3D)

# ----- Exports (C# serialized fields) -----
@export var fill_rate: float = 1.0
@export var fluid_scaler: Node3D
@export var fluid_renderers: Array[MeshInstance3D] = []
@export var decal_dip_material: StandardMaterial3D
@export var decal_clear_material: StandardMaterial3D
@export var fluid_hitboxes: Array[CollisionShape3D] = []
@export var volume_container: GenericReagentContainer

# ----- State -----
var _dipped_objects: Array[Node3D] = []
var _draining: bool = false

# C# GameEventResponse lists (kept for save/mod compatibility; invoked as signals).
var drain_start_responses: Array[Callable] = []
var drain_end_responses: Array[Callable] = []


func _ready() -> void:
	if not _has_detection_area():
		_setup_detection_area()


func _process(delta: float) -> void:
	# Remove dead references.
	for i in range(_dipped_objects.size() - 1, -1, -1):
		if not is_instance_valid(_dipped_objects[i]):
			_dipped_objects.remove_at(i)
	# Process each dipped object once per frame, then clear (C# clears at end).
	var to_process: Array[Node3D] = _dipped_objects.duplicate()
	for node in to_process:
		if node == null or node == self:
			continue
		_dip_decal(node)
		if not _is_authority():
			continue
		var container := _find_container(node)
		if container == null:
			continue
		if not GenericReagentContainer.is_mixable(container.container_type, GenericReagentContainer.InjectType.FLOOD):
			continue
		var spill_volume := minf(container.max_volume() - container.volume(), fill_rate * delta)
		if spill_volume <= 0.0:
			continue
		var spill := volume_container.spill(spill_volume)
		container.add_mix(spill, GenericReagentContainer.InjectType.FLOOD)
	_dipped_objects.clear()


# ----- Drain -----
func trigger_drain() -> void:
	for cb in drain_start_responses:
		cb.call(self)
	drain_started.emit(self)
	_drain_process()


# C# DrainProcess() coroutine: spill fillRate per fixed tick until empty.
func _drain_process() -> void:
	_draining = true
	while volume_container != null and volume_container.volume() > 0.0:
		volume_container.spill(fill_rate * get_physics_process_delta_time())
		await get_tree().physics_frame
	_draining = false
	for cb in drain_end_responses:
		cb.call(self)
	drain_ended.emit(self)


func is_draining() -> bool:
	return _draining


# ----- Dip detection (C# OnTriggerEnter / OnTriggerStay) -----
func _on_body_entered(body: Node3D) -> void:
	_register_dipped(body)

func _on_body_stayed(body: Node3D) -> void:
	_register_dipped(body)

func _on_body_exited(body: Node3D) -> void:
	_unregister_dipped(body)

func _on_area_entered(area: Area3D) -> void:
	var owner := area.get_parent()
	if owner is Node3D:
		_register_dipped(owner)

func _on_area_exited(area: Area3D) -> void:
	var owner := area.get_parent()
	if owner is Node3D:
		_unregister_dipped(owner)


func _register_dipped(node: Node3D) -> void:
	if node == null or _dipped_objects.has(node):
		return
	_dipped_objects.append(node)
	object_submerged.emit(node)


func _unregister_dipped(node: Node3D) -> void:
	_dipped_objects.erase(node)
	if node != null:
		object_removed.emit(node)


# ----- Visual feedback -----
# C# DipDecal paints a skinned-mesh decal. Godot has no direct equivalent;
# we approximate by briefly modulating the dipped node's materials.
func _dip_decal(node: Node3D) -> void:
	if volume_container == null or volume_container.volume() <= 0.0:
		return
	var color := volume_container.get_color()
	color.a = 1.0
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi == null:
			continue
		for surface in range(mi.get_surface_count()):
			var mat := mi.get_active_material(surface)
			if mat == null:
				continue
			if volume_container.is_cleaning_agent() and decal_clear_material != null:
				mat.albedo_color = decal_clear_material.albedo_color
			else:
				mat.albedo_color = color


func _on_reagent_container_changed(_contents, _inject_type) -> void:
	if volume_container == null:
		return
	var contents := volume_container.get_contents()
	var ratio := 0.0
	var max_vol := contents.get_max_volume()
	if max_vol > 0.0:
		ratio = contents.get_volume() / max_vol
	for r in fluid_renderers:
		if r == null:
			continue
		for surface in range(r.get_surface_count()):
			var mat := r.get_active_material(surface)
			if mat == null:
				continue
			mat.albedo_color = contents.get_color()
	if fluid_scaler != null:
		fluid_scaler.scale = Vector3(1.0, ratio, 1.0)


func has_any_fill_amount() -> bool:
	# If not empty, return true; if empty, return false.
	return volume_container != null and not volume_container.is_empty()


# ----- Wiring / helpers -----
func _is_authority() -> bool:
	return (multiplayer == null or multiplayer.is_server()) if is_inside_tree() else true


func _find_container(node: Node) -> GenericReagentContainer:
	if node is GenericReagentContainer:
		return node
	var container := node.get_node_or_null("GenericReagentContainer") as GenericReagentContainer
	if container != null:
		return container
	var current := node
	for i in range(4):
		current = current.get_parent() if current != null else null
		if current == null:
			break
		if current is GenericReagentContainer:
			return current
		var found := current.get_node_or_null("GenericReagentContainer") as GenericReagentContainer
		if found != null:
			return found
	return null


func _has_detection_area() -> bool:
	for child in get_children():
		if child is Area3D:
			return true
	return false


func _setup_detection_area() -> void:
	var area := Area3D.new()
	area.name = "FluidArea"
	area.collision_layer = 0
	area.collision_mask = 1
	var has_shape := false
	for child in get_children():
		if child is CollisionShape3D:
			area.add_child(child.duplicate())
			has_shape = true
			break
	if not has_shape:
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.0, 1.0, 2.0)
		col.shape = box
		area.add_child(col)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	area.area_entered.connect(_on_area_entered)
	area.area_exited.connect(_on_area_exited)
	if volume_container != null and volume_container.has_signal("contents_changed"):
		volume_container.contents_changed.connect(_on_reagent_container_changed)


func _exit_tree() -> void:
	if volume_container != null and volume_container.has_signal("contents_changed"):
		if volume_container.contents_changed.is_connected(_on_reagent_container_changed):
			volume_container.contents_changed.disconnect(_on_reagent_container_changed)
