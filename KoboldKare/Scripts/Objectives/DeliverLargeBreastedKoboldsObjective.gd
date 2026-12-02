extends ObjectiveWithSpaceBeam
class_name DeliverLargeBreastedKoboldsObjective
## DeliverLargeBreastedKoboldsObjective — ported from C# DeliverLargeBreastedKoboldsObjective.cs
## Complete when `max_kobolds` large-breasted kobolds (breastSize > 14) are sold.

@export var description: String = ""
@export var max_kobolds: int = 5
@export var sold_game_object_event: GameEventPhotonView

var kobold_count: int = 0

func register() -> void:
	super.register()
	if sold_game_object_event:
		sold_game_object_event.event.connect(_on_sold_object)

func unregister() -> void:
	if sold_game_object_event and sold_game_object_event.event.is_connected(_on_sold_object):
		sold_game_object_event.event.disconnect(_on_sold_object)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	kobold_count += 1
	trigger_update()
	if kobold_count >= max_kobolds:
		trigger_complete()

func _on_sold_object(obj: Node) -> void:
	var kobold = DragonMailObjective.find_kobold(obj)
	if kobold == null:
		return
	var genes = kobold.get_genes()
	if genes == null or genes.breast_size <= 14.0:
		return
	ObjectiveManager.network_advance(DragonMailObjective.node_position(space_beam_target), str(kobold.get_instance_id()))

func get_title() -> String:
	return title + " " + str(kobold_count) + "/" + str(max_kobolds)

func get_text_body() -> String:
	return description

func save(node: Dictionary) -> void:
	node["koboldCount"] = kobold_count

func load(node: Dictionary) -> void:
	if node.has("koboldCount"):
		kobold_count = int(node["koboldCount"])
		trigger_update()
