extends ObjectiveWithSpaceBeam
class_name PlantKoboldObjective
## PlantKoboldObjective — ported from C# PlantKoboldObjective.cs
## Complete when a kobold egg of `target_plant` is planted `max_plants` times.

@export var target_plant: ScriptablePlant
@export var max_plants: int = 1
@export var description: String = ""
@export var egg_scene: PackedScene
@export var mail_box: Node3D

var plants: int = 0

func register() -> void:
	super.register()
	Plant.add_planted_listener(_on_planted)
	# C#: if master client, instantiate the egg prefab at the mailbox.
	if egg_scene and is_inside_tree() and multiplayer.is_server():
		var egg = egg_scene.instantiate()
		get_tree().current_scene.add_child(egg)
		egg.global_position = DragonMailObjective.node_position(mail_box)

func unregister() -> void:
	Plant.remove_planted_listener(_on_planted)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	plants += 1
	trigger_update()
	if plants >= max_plants:
		trigger_complete()

func _on_planted(obj: Node, plant: ScriptablePlant) -> void:
	if plant == target_plant:
		var pos = DragonMailObjective.node_position(obj)
		ObjectiveManager.network_advance(pos, "PlantKoboldObjective" + (str(obj.get_instance_id()) if obj else ""))

func get_title() -> String:
	return title + " " + str(plants) + "/" + str(max_plants)

func get_text_body() -> String:
	return description

func save(node: Dictionary) -> void:
	node["plants"] = plants

func load(node: Dictionary) -> void:
	if node.has("plants"):
		plants = int(node["plants"])
		trigger_update()
