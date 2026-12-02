extends Node

class_name TerrainAudio

# Represents a pair of a terrain layer and its associated physics material.
class TerrainLayerPhysicsAudioGroupTuple:
	var layer : Resource
	var material : PhysicsMaterial
	
	func _init(l : Resource) -> void:
		layer = l

@export var pairs: Array = []

var target_terrain : Node3D

func _ready() -> void:
	target_terrain = get_parent()
	if not Engine.is_editor_hint():
		return
	if pairs.size() != _get_terrain_layer_count():
		pairs.clear()
		for i in range(_get_terrain_layer_count()):
			var layer_res = _get_terrain_layer(i)
			pairs.append(TerrainLayerPhysicsAudioGroupTuple.new(layer_res))

func get_material_at_point(contact_point : Vector3) -> PhysicsMaterial:
	var dominant_index = _get_dominant_texture(contact_point)
	if dominant_index >= 0 and dominant_index < pairs.size():
		return pairs[dominant_index].material
	return null

# --- Helper methods for terrain data (mocked for Godot) ---

func _get_terrain_layer_count() -> int:
	# Replace with actual logic to retrieve the number of layers from your terrain node.
	if target_terrain.has_method("get_layer_count"):
		return target_terrain.get_layer_count()
	return 0

func _get_terrain_layer(index : int) -> Resource:
	# Replace with actual logic to retrieve a layer resource.
	if target_terrain.has_method("get_layer"):
		return target_terrain.get_layer(index)
	return null

func _get_texture_mix(world_pos : Vector3) -> PackedFloat32Array:
	var map_x = int(((world_pos.x - target_terrain.global_transform.origin.x) / target_terrain.size.x) * target_terrain.alphamap_width)
	var map_z = int(((world_pos.z - target_terrain.global_transform.origin.z) / target_terrain.size.z) * target_terrain.alphamap_height)

	# Assuming get_alphamaps returns a 3D array [x, z, layer]
	var splatmap_data = target_terrain.get_alphamaps(map_x, map_z, 1, 1)
	var cell_mix : PackedFloat32Array = []
	for i in range(splatmap_data.size()):
		cell_mix.append(splatmap_data[i])
	return cell_mix

func _get_dominant_texture(world_pos : Vector3) -> int:
	var mix = _get_texture_mix(world_pos)
	var max_mix = 0.0
	var max_index = -1
	for i in range(mix.size()):
		if mix[i] > max_mix:
			max_mix = mix[i]
			max_index = i
	return max_index