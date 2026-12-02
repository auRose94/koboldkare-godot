extends ObjectiveWithSpaceBeam
class_name DeliverThePerfectKobold
## DeliverThePerfectKobold — ported from C# DeliverThePerfectKobold.cs
## Complete when a kobold whose genes sum to >210 is sold.

@export var description: String = ""
@export var sold_game_object_event: GameEventPhotonView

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
	trigger_complete()

func _on_sold_object(obj: Node) -> void:
	var kobold = DragonMailObjective.find_kobold(obj)
	if kobold == null:
		return
	var genes = kobold.get_genes()
	if genes == null:
		return
	# C#: baseSize + fatSize + ballSize + bellySize + dickSize + dickThickness + maxEnergy + fatSize > 210f
	# (original double-counts fatSize — preserved for parity)
	var sum: float = genes.base_size + genes.fat_size + genes.ball_size + genes.belly_size \
		+ genes.dick_size + genes.dick_thickness + genes.max_energy + genes.fat_size
	if sum > 210.0:
		ObjectiveManager.network_advance(DragonMailObjective.node_position(space_beam_target), str(kobold.get_instance_id()))

func get_title() -> String:
	return title + " 0/1"

func get_text_body() -> String:
	return description
