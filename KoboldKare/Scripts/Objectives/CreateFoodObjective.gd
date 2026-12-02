extends ObjectiveWithSpaceBeam
class_name CreateFoodObjective
## CreateFoodObjective — ported from C# CreateFoodObjective.cs
## Complete when `food_needed` filtered foods are created with the bucket weapon.

@export var description: String = ""
@export var reagent_filter: Array[Resource] = []
@export var food_needed: int = 4

var food_made: int = 0

func register() -> void:
	super.register()
	BucketWeapon.add_food_created_listener(_on_food_created)

func unregister() -> void:
	BucketWeapon.remove_food_created_listener(_on_food_created)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	food_made += 1
	trigger_update()
	if food_made >= food_needed:
		trigger_complete()

func _on_food_created(bucket: Node, food: Resource) -> void:
	if not reagent_filter.is_empty() and not reagent_filter.has(food):
		return
	var pos = DragonMailObjective.node_position(bucket)
	ObjectiveManager.network_advance(pos, str(bucket.get_instance_id()) if bucket else "")

func get_title() -> String:
	return title + " " + str(food_made) + "/" + str(food_needed)

func get_text_body() -> String:
	return description

func save(node: Dictionary) -> void:
	node["foodMade"] = food_made

func load(node: Dictionary) -> void:
	if node.has("foodMade"):
		food_made = int(node["foodMade"])
		trigger_update()
