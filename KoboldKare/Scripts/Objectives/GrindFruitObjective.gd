extends ObjectiveWithSpaceBeam
class_name GrindFruitObjective
## GrindFruitObjective — ported from C# GrindFruitObjective.cs
## Complete when `max_fruit` fruits are ground (grinder or electric blender).

@export var description: String = ""
@export var fruit_scene: PackedScene
@export var fruit_spawn_location: Node3D
@export var success_spawn_location: Node3D
@export var max_fruit: int = 4

var fruit_count: int = 0

func register() -> void:
	super.register()
	GrinderManager.add_ground_grind_listener(_on_ground_grind)
	ElectricBlender.add_grinded_object_listener(_on_blender_grinded)
	# C#: if master client, instantiate the fruit room object at its spawn location.
	if fruit_scene and is_inside_tree() and multiplayer.is_server():
		var fruit = fruit_scene.instantiate()
		get_tree().current_scene.add_child(fruit)
		fruit.global_position = DragonMailObjective.node_position(fruit_spawn_location)

func unregister() -> void:
	GrinderManager.remove_ground_grind_listener(_on_ground_grind)
	ElectricBlender.remove_grinded_object_listener(_on_blender_grinded)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	fruit_count += 1
	trigger_update()
	if fruit_count >= max_fruit:
		trigger_complete()

func _on_ground_grind(kobold: Node) -> void:
	# C# OnGrindedObject(int viewID, ReagentContents contents)
	var pos = DragonMailObjective.node_position(success_spawn_location)
	ObjectiveManager.network_advance(pos, str(kobold.get_instance_id()) if kobold else "")

func _on_blender_grinded(view_id: int, _contents: Dictionary) -> void:
	var pos = DragonMailObjective.node_position(success_spawn_location)
	ObjectiveManager.network_advance(pos, str(view_id))

func get_title() -> String:
	return title + " " + str(fruit_count) + "/" + str(max_fruit)

func get_text_body() -> String:
	return description

func save(node: Dictionary) -> void:
	node["fruitCount"] = fruit_count

func load(node: Dictionary) -> void:
	if node.has("fruitCount"):
		fruit_count = int(node["fruitCount"])
		trigger_update()
