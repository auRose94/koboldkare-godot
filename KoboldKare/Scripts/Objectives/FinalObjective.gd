extends ObjectiveWithSpaceBeam
class_name FinalObjective
## FinalObjective — ported from C# FinalObjective.cs
## Complete when the final kobold is delivered.

@export var description: String = ""

func register() -> void:
	super.register()
	KoboldDelivery.add_spawned_kobold_listener(_on_spawned_kobold)

func unregister() -> void:
	KoboldDelivery.remove_spawned_kobold_listener(_on_spawned_kobold)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	trigger_complete()

func _on_spawned_kobold(kobold: Node) -> void:
	ObjectiveManager.network_advance(DragonMailObjective.node_position(kobold), str(kobold.get_instance_id()) if kobold else "")

func get_text_body() -> String:
	return description

func get_title() -> String:
	return title
