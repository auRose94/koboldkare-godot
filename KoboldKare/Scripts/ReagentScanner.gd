extends Node3D
class_name ReagentScanner

# Exported references to scene nodes
@export var animator: AnimationPlayer
@export var center: Node3D
@export var canvas: Control
@export var scanner_display: Control
@export var idle_display: Control
@export var scan_beam: Control
@export var nothing_found_display: Control
@export var scanner_ui_prefab: PackedScene
@export var laser_emitter_location: Node3D
@export var scan_delay: float = 0.09

# Networking and state
var firing: bool = false
var _scan_coroutine: Node = null

# Signals for success/failure (simplified from UnityEvents)
signal on_success
signal on_failure

func _ready() -> void:
	# Initialize networking if needed (host/authority)
	# The weapon is assumed to be owned by a player; RPCs are used.
	pass

# --- RPC methods (replacing Photon RPCs) ---

@rpc("any_peer", "call_local", "reliable")
func on_fire_rpc(player_view_id: int) -> void:
	# Base weapon fire logic would be here, but we're just implementing scanner.
	if firing:
		return
	firing = true
	scan_beam.visible = true
	idle_display.visible = false
	# Perform the scan
	_scan()

@rpc("any_peer", "call_local", "reliable")
func on_end_fire_rpc(view_id: int) -> void:
	firing = false

@rpc("any_peer", "call_local", "reliable")
func on_grab_rpc(kobold_id: int) -> void:
	animator.set("parameters/open", true)

@rpc("any_peer", "call_local", "reliable")
func on_release_rpc(kobold_id: int, velocity: Vector3) -> void:
	animator.set("parameters/open", false)

# --- Core scanning logic ---

func _scan() -> void:
	# Sphere cast from the emitter
	var space_state := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = 0.75
	
	var query_params := PhysicsShapeQueryParameters3D.new()
	query_params.shape = shape
	query_params.transform = Transform3D(Basis.IDENTITY, laser_emitter_location.global_position - laser_emitter_location.global_transform.basis.z * 0.25)
	query_params.collision_mask = GameManager.instance.water_spray_hit_mask
	query_params.exclude = []
	
	var hits := space_state.intersect_shape(query_params, 32)
	if hits.is_empty():
		_show_no_reagents()
		return
	
	# Sort hits by distance
	hits.sort_custom(func(a, b): return a.position.distance_to(laser_emitter_location.global_position) < b.position.distance_to(laser_emitter_location.global_position))
	
	# Find the first hit with a reagent container
	var containers: Array[GenericReagentContainer] = []
	for hit in hits:
		var collider = hit.collider
		if collider is GenericReagentContainer:
			containers.append(collider)
			break
		# Also check parent nodes for containers
		var parent = collider.get_parent()
		while parent:
			if parent is GenericReagentContainer:
				containers.append(parent)
				break
			parent = parent.get_parent()
		if containers.size() > 0:
			break
	
	if containers.is_empty():
		_show_no_reaction()
		return
	
	# Aggregate all reagent contents
	var all_reagents := ReagentContents.new()
	for container in containers:
		all_reagents.add_mix(container.peek())
	
	# Render the UI
	_render_screen(all_reagents)

func _show_no_reaction() -> void:
	# Stop any ongoing rendering
	_stop_scan()
	var empty := ReagentContents.new()
	_render_screen(empty)

func _render_screen(reagents: ReagentContents) -> void:
	# Clear previous UI
	for child in scanner_display.get_children():
		child.queue_free()
	
	# Wait for scan delay
	await get_tree().create_timer(scan_delay).timeout
	scan_beam.visible = false
	
	if reagents.volume <= 0.0:
		on_failure.emit()
		nothing_found_display.visible = true
	else:
		nothing_found_display.visible = false
	
	on_success.emit()
	
	# Populate the UI
	var max_volume: float = reagents.get_volume()
	for reagent in ReagentDatabase.get_assets():
		var r_volume := reagents.get_volume_of(reagent)
		if r_volume <= 0.05:
			continue
		var width01 := r_volume / max_volume
		var ui_entry := scanner_ui_prefab.instantiate()
		scanner_display.add_child(ui_entry)
		var label: Label = ui_entry.get_node("Label")
		var level: ColorRect = ui_entry.get_node("Level")
		label.text = reagent.get_localized_name() + ": " + str(r_volume).pad_decimals(2)
		level.color = reagent.get_color().lerp(Color.BLACK, 0.75)
		label.color = Color.WHITE
		level.size.x = width01 * ui_entry.size.x
		await get_tree().create_timer(scan_delay).timeout

# --- Utility methods (from original) ---

func get_weapon_position_offset(grabber: Node3D) -> Vector3:
	return grabber.global_transform.basis.y * 0.1 + grabber.global_transform.basis.x * 0.5 - grabber.global_transform.basis.z * 0.25

func should_save() -> bool:
	return true

func get_worth() -> float:
	return 15.0

func can_grab(kobold) -> bool:
	return true

func grab_transform() -> Node3D:
	return center

# --- Networking helper to call RPCs ---

func _call_fire_rpc() -> void:
	rpc("on_fire_rpc", multiplayer.get_unique_id())

func _call_end_fire_rpc() -> void:
	rpc("on_end_fire_rpc", multiplayer.get_unique_id())

func _call_grab_rpc(kobold_id: int) -> void:
	rpc("on_grab_rpc", kobold_id)

func _call_release_rpc(kobold_id: int, velocity: Vector3) -> void:
	rpc("on_release_rpc", kobold_id, velocity)

func _stop_scan() -> void:
	pass

func _show_no_reagents() -> void:
	pass
