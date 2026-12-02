extends ObjectiveWithSpaceBeam
class_name SellKoboldObjective
## SellKoboldObjective — ported from C# SellKoboldObjective.cs
## Complete when `max_kobolds` kobolds are sold.

@export var max_kobolds: int = 1
@export var kobold: String = ""
@export var sold_object_event: GameEventPhotonView

var kobolds: int = 0

func register() -> void:
	super.register()
	if sold_object_event:
		sold_object_event.event.connect(_on_entity_sold)

func unregister() -> void:
	if sold_object_event and sold_object_event.event.is_connected(_on_entity_sold):
		sold_object_event.event.disconnect(_on_entity_sold)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	kobolds += 1
	trigger_update()
	if kobolds >= max_kobolds:
		trigger_complete()

func _on_entity_sold(obj: Node) -> void:
	if DragonMailObjective.find_kobold(obj) != null:
		ObjectiveManager.network_advance(DragonMailObjective.node_position(obj), (str(obj.get_instance_id()) if obj else "") + str(kobolds))

func get_text_body() -> String:
	return kobold + " " + str(kobolds) + "/" + str(max_kobolds)

func save(node: Dictionary) -> void:
	node["kobolds"] = kobolds

func load(node: Dictionary) -> void:
	if node.has("kobolds"):
		kobolds = int(node["kobolds"])
		trigger_update()
