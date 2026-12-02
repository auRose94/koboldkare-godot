extends DragonMailObjective
class_name CumflateObjective
## CumflateObjective — ported from C# CumflateObjective.cs
## Complete when a container is filled to >80% with reagents A and B, `cumflated_max` times.

@export var description: String = ""
@export var reagent_type_a: Resource
@export var reagent_type_b: Resource
@export var cumflated_max: int = 5

var cumflated: int = 0

func register() -> void:
	super.register()
	GenericReagentContainer.add_container_filled_callback(_on_container_filled)

func unregister() -> void:
	GenericReagentContainer.remove_container_filled_callback(_on_container_filled)
	super.unregister()

func _on_container_filled(container: Node) -> void:
	if container == null or not container.has_method("get_volume_of"):
		return
	var volume_a = container.get_volume_of(reagent_type_a)
	var volume_b = container.get_volume_of(reagent_type_b)
	if volume_a + volume_b > container.max_volume() * 0.8:
		cumflated += 1
		trigger_update()
	if cumflated >= cumflated_max:
		trigger_complete()

func get_text_body() -> String:
	return description

func get_title() -> String:
	return title + " " + str(cumflated) + "/" + str(cumflated_max)

func save(node: Dictionary) -> void:
	node["cumflated"] = cumflated

func load(node: Dictionary) -> void:
	if node.has("cumflated"):
		cumflated = int(node["cumflated"])
		trigger_update()
