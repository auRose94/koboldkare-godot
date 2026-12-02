extends ObjectiveWithSpaceBeam
class_name DildoStuffingObjective
## DildoStuffingObjective — ported from C# DildoStuffingObjective.cs
## Complete when a kobold has `min_dildos_inserted` distinct dildos inserted simultaneously.

@export var description: String = ""
@export var min_dildos_inserted: int = 3

# kobold (Node) -> Array of inserted dildos (C# Dictionary<Kobold, HashSet<Dildo>>)
var penetration_memory: Dictionary = {}

func _add_insertion(kobold: Node, dildo: Node) -> void:
	if not penetration_memory.has(kobold):
		penetration_memory[kobold] = []
	if not penetration_memory[kobold].has(dildo):
		penetration_memory[kobold].append(dildo)
	trigger_update()
	if penetration_memory[kobold].size() >= min_dildos_inserted:
		ObjectiveManager.network_advance(DragonMailObjective.node_position(kobold), str(kobold.get_instance_id()))

func _remove_insertion(kobold: Node, dildo: Node) -> void:
	if not penetration_memory.has(kobold):
		penetration_memory[kobold] = []
	penetration_memory[kobold].erase(dildo)
	trigger_update()

func register() -> void:
	penetration_memory.clear()
	super.register()
	Dildo.add_penetrate_start_listener(_on_penetrate_start)
	Dildo.add_penetrate_end_listener(_on_penetrate_end)

func unregister() -> void:
	Dildo.remove_penetrate_start_listener(_on_penetrate_start)
	Dildo.remove_penetrate_end_listener(_on_penetrate_end)
	super.unregister()
	penetration_memory.clear()

func _on_penetrate_start(penetrator: Node, penetrable: Node) -> void:
	var dildo = _find_dildo_in_parent(penetrator)
	var kobold = DragonMailObjective.find_kobold_in_parent(penetrable)
	if dildo != null and kobold != null:
		_add_insertion(kobold, dildo)

func _on_penetrate_end(penetrator: Node, penetrable: Node) -> void:
	var dildo = _find_dildo_in_parent(penetrator)
	var kobold = DragonMailObjective.find_kobold_in_parent(penetrable)
	if dildo != null and kobold != null:
		_remove_insertion(kobold, dildo)

func _find_dildo_in_parent(obj: Node) -> Node:
	var node: Node = obj
	while node != null:
		if node is Dildo:
			return node
		node = node.get_parent()
	return null

func advance(position: Vector3) -> void:
	super.advance(position)
	trigger_complete()

func get_title() -> String:
	var best := 0
	for inserted in penetration_memory.values():
		best = maxi(best, inserted.size())
	return title + " " + str(best) + "/" + str(min_dildos_inserted)

func get_text_body() -> String:
	return description
