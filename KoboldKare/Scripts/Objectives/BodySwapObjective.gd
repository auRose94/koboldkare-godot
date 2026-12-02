extends ObjectiveWithSpaceBeam
class_name BodySwapObjective
## BodySwapObjective — ported from C# BodySwapObjective.cs
## Complete when a body swap involving a player-controlled kobold occurs.

@export var description: String = ""

func register() -> void:
	super.register()
	BrainSwapperMachine.add_body_swapped_listener(_on_body_swap)

func unregister() -> void:
	BrainSwapperMachine.remove_body_swapped_listener(_on_body_swap)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	trigger_complete()

func _on_body_swap(kobold_a: Node, kobold_b: Node) -> void:
	# C# advanced when a local player was tagged with either kobold;
	# simplified to: advance with the first non-null swapped kobold.
	if kobold_a != null:
		ObjectiveManager.network_advance(DragonMailObjective.node_position(kobold_a), str(kobold_a.get_instance_id()))
	elif kobold_b != null:
		ObjectiveManager.network_advance(DragonMailObjective.node_position(kobold_b), str(kobold_b.get_instance_id()))

func get_text_body() -> String:
	return description

func get_title() -> String:
	return title + " 0/1"
