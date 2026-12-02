# NOTE: no class_name — the global name `InflatableBelly` is owned by the
# Inflatable addon (addons/com.naelstrof.inflatable/InflatableBelly.gd).
extends Node

@export var blend_shape_start_name: String
@export var blend_shape_continue_name: String
@export var target_transform: Node3D
@export var skinned_mesh_renderers: Array[MeshInstance3D] = []
@export var skin_jig: Node3D  # Simplified jiggle skin reference

var skin_zone: Node3D = null
var skin_zone_start_radius: float = 0.0
var blendshape_start_ids: Array[int] = []
var blendshape_continue_ids: Array[int] = []

func _ready() -> void:
	blendshape_start_ids.clear()
	blendshape_continue_ids.clear()
	for renderer in skinned_mesh_renderers:
		var id = _get_blend_shape_index(renderer, blend_shape_start_name)
		if id == -1:
			push_error("Cannot find blendshape %s on mesh %s" % [blend_shape_start_name, renderer.mesh])
		blendshape_start_ids.append(id)
		var continue_id = _get_blend_shape_index(renderer, blend_shape_continue_name)
		if continue_id == -1:
			push_error("Cannot find blendshape %s on mesh %s" % [blend_shape_continue_name, renderer.mesh])
		blendshape_continue_ids.append(continue_id)
	
	if skin_jig != null and target_transform != null:
		# Find a child node that has a 'radius' property and is attached to the target transform
		for child in skin_jig.get_children():
			if child.has_method("get_radius") or "radius" in child:
				if child.global_position == target_transform.global_position:
					skin_zone = child
					break
		if skin_zone != null and "radius" in skin_zone:
			skin_zone_start_radius = skin_zone.radius
		else:
			skin_zone = null

func add_target_renderer(renderer: MeshInstance3D) -> void:
	if skinned_mesh_renderers.has(renderer):
		return
	skinned_mesh_renderers.append(renderer)
	var id = _get_blend_shape_index(renderer, blend_shape_start_name)
	if id == -1:
		push_warning("Cannot find blendshape %s on mesh %s. This may be intended, though it won't receive belly changes." % [blend_shape_start_name, renderer.mesh])
	blendshape_start_ids.append(id)
	var continue_id = _get_blend_shape_index(renderer, blend_shape_continue_name)
	if continue_id == -1:
		push_warning("Cannot find blendshape %s on mesh %s. This may be intended, though it won't receive belly changes." % [blend_shape_continue_name, renderer.mesh])
	blendshape_continue_ids.append(continue_id)

func remove_target_renderer(renderer: MeshInstance3D) -> void:
	var index := skinned_mesh_renderers.find(renderer)
	if index == -1:
		return
	skinned_mesh_renderers.remove_at(index)
	blendshape_start_ids.remove_at(index)
	blendshape_continue_ids.remove_at(index)

func on_size_changed(new_size: float) -> void:
	var start_weight: float = clampf(new_size, 0.0, 1.0)
	for i in range(skinned_mesh_renderers.size()):
		var continue_weight: float = max(0.0, new_size - 1.0)
		if blendshape_start_ids[i] != -1:
			skinned_mesh_renderers[i].set_blend_shape_weight(blendshape_start_ids[i], start_weight * 100.0)
		if blendshape_continue_ids[i] != -1:
			skinned_mesh_renderers[i].set_blend_shape_weight(blendshape_continue_ids[i], continue_weight * 100.0)
	if skin_zone != null:
		skin_zone.radius = skin_zone_start_radius + max(0.0, new_size - 1.0) * 0.1

func _get_blend_shape_index(renderer: MeshInstance3D, name: String) -> int:
	if renderer.mesh == null:
		return -1
	var count: int = renderer.mesh.get_blend_shape_count()
	for i in range(count):
		if renderer.mesh.get_blend_shape_name(i) == name:
			return i
	return -1
