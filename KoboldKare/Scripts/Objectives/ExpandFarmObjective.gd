extends ObjectiveWithSpaceBeam
class_name ExpandFarmObjective
## ExpandFarmObjective — ported from C# ExpandFarmObjective.cs
## Complete when a debris tile is cleared (or immediately if no debris tile exists).

@export var description: String = ""

func register() -> void:
	# C#: find a debris SoilTile and aim the space beam at it, before base.Register().
	var found := false
	for tile in _find_soil_tiles():
		if tile.get_debris():
			space_beam_target = tile
			found = true
			break
	super.register()
	SoilTile.add_tile_cleared_listener(_on_tile_clear)
	if not found:
		# C# thinker.StartCoroutine(WaitThenClear()) — wait a frame, then complete.
		_delayed_complete()

func unregister() -> void:
	SoilTile.remove_tile_cleared_listener(_on_tile_clear)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	trigger_complete()

func _on_tile_clear(tile: Node) -> void:
	ObjectiveManager.network_advance(DragonMailObjective.node_position(tile), str(tile.get_instance_id()) if tile else "")

func _delayed_complete() -> void:
	if is_inside_tree():
		await get_tree().process_frame
	trigger_complete()

func _find_soil_tiles() -> Array:
	var result: Array = []
	if not is_inside_tree():
		return result
	var root := get_tree().current_scene
	if root != null:
		_collect_soil_tiles(root, result)
	return result

func _collect_soil_tiles(node: Node, result: Array) -> void:
	if node is SoilTile:
		result.append(node)
	for child in node.get_children():
		_collect_soil_tiles(child, result)

func get_title() -> String:
	return title + " 0/1"

func get_text_body() -> String:
	return description
