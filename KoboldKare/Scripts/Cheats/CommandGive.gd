extends Node
class_name CommandGive

# Constants for parameters
const PARAMETERS = ["stars", "money", "dosh", "dollars", "machines"]

# Path to the bucket scene (replace with actual path)
const BUCKET_SCENE_PATH = "res://Scenes/Bucket.tscn"

# Reference to the reagent database (autoload or global)
var reagent_database: Node

# Reference to the objective manager (autoload or global)
var objective_manager: Node

# Reference to the money holder (autoload or global)
var money_holder: Node

# Reference to the cheats processor (autoload or global)
var cheats_processor: Node

func _init():
	# Initialize references to autoloads or globals
	reagent_database = get_node("/root/ReagentDatabase")
	objective_manager = get_node("/root/ObjectiveManager")
	money_holder = get_node("/root/MoneyHolder")
	cheats_processor = get_node("/root/CheatsProcessor")

func get_arg0() -> String:
	return "/give"

func execute(output: String, k, args: Array) -> void:
	# Check if cheats are enabled
	if not cheats_processor.get_cheats_enabled():
		throw_command_exception("Cheats are not enabled, use `/cheats 1` to enable cheats.")

	if args.size() < 2:
		throw_command_exception("/give requires at least one argument. Use /list to find what you can spawn.")

	var item_name = args[1]
	var kobold_transform = k.get_node("hip").global_transform
	var spawn_position = kobold_transform.origin + kobold_transform.basis.z

	# Try to spawn a prefab from the resource cache
	if _try_spawn_prefab(item_name, spawn_position, output):
		return

	# Try to spawn a reagent bucket
	if _try_spawn_reagent(item_name, args, spawn_position, k, output):
		return

	# Handle special commands
	match item_name.to_lower():
		"stars":
			_give_stars(args, output)
		"money", "dosh", "dollars":
			_give_money(args, k, output)
		"machines":
			_construct_all_machines(output)
		_:
			throw_command_exception("Unknown item: " + item_name)

func _try_spawn_prefab(item_name: String, spawn_position: Vector3, output: String) -> bool:
	# In single-player, we can check if the item name matches a known scene path
	var scene_path = "res://Prefabs/" + item_name + ".tscn"
	if ResourceLoader.exists(scene_path):
		var scene = load(scene_path)
		var instance = scene.instantiate()
		get_tree().current_scene.add_child(instance)
		instance.global_transform.origin = spawn_position
		output += "Spawned " + item_name + ".\n"
		return true
	return false

func _try_spawn_reagent(item_name: String, args: Array, spawn_position: Vector3, k: Node, output: String) -> bool:
	if reagent_database.has_method("try_get_asset"):
		var reagent = reagent_database.try_get_asset(item_name)
		if reagent != null:
			var bucket_scene = load(BUCKET_SCENE_PATH)
			var bucket = bucket_scene.instantiate()
			get_tree().current_scene.add_child(bucket)
			bucket.global_position = spawn_position

			var contents = reagent_database.create_reagent_contents()
			var amount = 20.0
			if args.size() > 2 and float(args[2]) is float:
				amount = float(args[2])
			contents.add_mix(reagent.get_reagent(amount))
			bucket.force_mix(contents, k, GenericReagentContainer.InjectType.INJECT)
			output += "Spawned bucket filled with " + str(amount) + " " + item_name + ".\n"
			return true
	return false

func _give_stars(args: Array, output: String) -> void:
	var value = 999
	if args.size() > 2 and int(args[2]) is int:
		value = int(args[2])
	objective_manager.give_stars(value)
	output += "Gave " + str(value) + " stars.\n"

func _give_money(args: Array, k: Node, output: String) -> void:
	var value = 999.0
	if args.size() > 2 and float(args[2]) is float:
		value = float(args[2])
	money_holder.add_money(value)
	output += "Gave " + str(value) + " money to " + k.name + ".\n"

func _construct_all_machines(output: String) -> void:
	var contracts = get_tree().get_nodes_in_group("MachineConstructionContract")
	for contract in contracts:
		contract.force_state(true)
	output += "Constructed all " + str(contracts.size()) + " machines.\n"

func throw_command_exception(message: String) -> void:
	# In Godot, we can just push_error or raise an exception
	push_error(message)
	# Optionally, we could use a custom exception class, but for simplicity we'll just return
