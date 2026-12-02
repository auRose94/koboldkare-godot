extends DragonMailObjective
class_name CumThroughObjective
## CumThroughObjective — ported from C# CumThroughObjective.cs
## Complete when cum passes through a kobold.

@export var description: String = ""

func register() -> void:
	super.register()
	DickDescriptor.add_cum_through_listener(_on_cum_through)

func unregister() -> void:
	DickDescriptor.remove_cum_through_listener(_on_cum_through)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	trigger_complete()

func _on_cum_through(penetrable: Node) -> void:
	var kobold = DragonMailObjective.find_kobold_in_parent(penetrable)
	if kobold == null:
		return
	ObjectiveManager.network_advance(DragonMailObjective.node_position(kobold), str(kobold.get_instance_id()))

func get_title() -> String:
	return title

func get_text_body() -> String:
	return description
