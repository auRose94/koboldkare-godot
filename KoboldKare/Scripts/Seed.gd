extends GenericUsable
class_name Seed
## Seed — ported from C# Seed.cs (GenericUsable, IValuedGood)
## Plantable seed: finds the nearest plantable SoilTile within spacing and
## requests planting via the tile's plant RPC (genes + plant id).

@export var worth: float = 5.0
@export var display_sprite: Texture2D
@export var spacing: float = 1.0
@export var plant: ScriptablePlant

var genes: KoboldGenes = null
var waiting_on_plant: bool = false


func get_sprite(_kobold: Node) -> Texture2D:
	return display_sprite


func get_worth() -> float:
	return worth


func can_use(_kobold: Node) -> bool:
	for tile in _find_plantable_tiles():
		return not waiting_on_plant
	return false


func local_use(_kobold: Node) -> void:
	# C# LocalUse: pick the nearest plantable tile, then PlantRPC with genes + plant id.
	var soil_tile: SoilTile = null
	var best_distance := INF
	for tile in _find_plantable_tiles():
		var distance: float = tile.global_position.distance_to(global_position)
		if distance < best_distance:
			soil_tile = tile
			best_distance = distance
	if soil_tile == null:
		return
	if genes == null:
		genes = KoboldGenes.new()
		genes.randomize()
	var spawn_data: PackedByteArray = JSON.stringify(genes.save_dict()).to_ascii_buffer()
	soil_tile.plant_rpc(Plant.get_id(plant), spawn_data)


func _find_plantable_tiles() -> Array:
	# C#: Physics.OverlapSphere(position, spacing, plantHitMask) then GetComponentInParent<SoilTile>.
	var results: Array = []
	if not is_inside_tree():
		return results
	var gm = GameManager.instance
	var mask: int = gm.plant_hit_mask if gm else 1
	var space_state := get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = spacing
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	query.collision_mask = mask
	query.collide_with_areas = true
	var hits := space_state.intersect_shape(query, 16)
	for hit in hits:
		var collider: Node = hit.get("collider")
		if collider == null:
			continue
		var tile := _find_soil_tile_in_parent(collider)
		if tile != null and tile.get_plantable() and not results.has(tile):
			results.append(tile)
	return results


func _find_soil_tile_in_parent(obj: Node) -> Node:
	var node := obj
	while node != null:
		if node is SoilTile:
			return node
		node = node.get_parent()
	return null


# ----- C# ISavable -----
func save(node: Dictionary = {}) -> void:
	super.save(node)
	if genes == null:
		genes = KoboldGenes.new()
		genes.randomize()
	genes.save(node, "genes")


func load(data: Dictionary = {}) -> void:
	super.load(data)
	var new_genes := KoboldGenes.new()
	new_genes.load(data, "genes")
	genes = new_genes
