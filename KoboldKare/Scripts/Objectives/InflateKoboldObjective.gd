extends DragonMailObjective
class_name InflateKoboldObjective
## InflateKoboldObjective — ported from C# InflateKoboldObjective.cs
## Complete when a large container (>20 volume) holding a kobold is inflated.

@export var description: String = ""

func register() -> void:
	super.register()
	GenericReagentContainer.add_container_inflated_callback(_on_inflated)

func unregister() -> void:
	GenericReagentContainer.remove_container_inflated_callback(_on_inflated)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	trigger_complete()

func _on_inflated(container: Node) -> void:
	if container == null or not container.has_method("max_volume"):
		return
	if container.max_volume() > 20.0:
		var kobold = DragonMailObjective.find_kobold_in_parent(container)
		if kobold != null:
			ObjectiveManager.network_advance(DragonMailObjective.node_position(kobold), str(kobold.get_instance_id()))

func get_title() -> String:
	return title

func get_text_body() -> String:
	return description
