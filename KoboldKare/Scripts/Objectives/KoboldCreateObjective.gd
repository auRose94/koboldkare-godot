extends DragonMailObjective
class_name KoboldCreateObjective
## KoboldCreateObjective — ported from C# KoboldCreateObjective.cs
## Complete when `max_kobolds` kobolds are spawned on the farm.

@export var max_kobolds: int = 1
@export var description: String = ""

var kobolds: int = 0

func register() -> void:
	super.register()
	FarmSpawnEventHandler.add_listener(_on_entity_spawn)

func unregister() -> void:
	FarmSpawnEventHandler.remove_listener(_on_entity_spawn)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	kobolds += 1
	trigger_update()
	if kobolds >= max_kobolds:
		trigger_complete()

func _on_entity_spawn(obj: Node) -> void:
	if DragonMailObjective.find_kobold(obj) != null:
		ObjectiveManager.network_advance(DragonMailObjective.node_position(obj), str(obj.get_instance_id()) if obj else "")

func get_text_body() -> String:
	return description

func get_title() -> String:
	return title + " " + str(kobolds) + "/" + str(max_kobolds)

func save(node: Dictionary) -> void:
	node["kobolds"] = kobolds

func load(node: Dictionary) -> void:
	if node.has("kobolds"):
		kobolds = int(node["kobolds"])
		trigger_update()
