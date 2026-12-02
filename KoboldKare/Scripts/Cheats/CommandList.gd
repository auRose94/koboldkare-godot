extends Command

const PARAMETERS = [
	"dicks",
	"equipment",
	"kobolds",
	"objects",
	"players",
	"prefabs",
	"reagents"
]

func get_arg0() -> String:
	return "/list"

func execute(output: String, k, args: Array) -> void:
	super.execute(output, k, args)
	var did_something := false

	if args.size() == 1 or args[1] == "prefabs" or args[1] == "objects":
		output += "Objects = {\n"
		for key in PrefabRegistry.get_instance().get_all_keys():
			output += key + ",\n"
		output += "}\n"
		did_something = true

	if args.size() == 1 or args[1] == "kobolds":
		output += "Kobolds = {\n"
		for key in PrefabRegistry.get_instance().get_all_keys():
			var prefab = PrefabRegistry.get_instance().get_prefab(key)
			if prefab != null and prefab.has_method("is_kobold"):
				output += key + ",\n"
		output += "}\n"
		did_something = true

	if args.size() == 1 or args[1] == "dicks":
		output += "Dicks = {\n"
		for info in GameManager.get_penis_database().get_valid_prefab_reference_infos():
			output += info.get_key() + ",\n"
		output += "}\n"
		did_something = true

	if args.size() == 1 or args[1] == "reagents":
		output += "Reagents = {\n"
		for reagent in ReagentDatabase.get_assets():
			output += reagent.name + ",\n"
		output += "}\n"
		did_something = true

	if args.size() == 1 or args[1] == "equipment":
		output += "Equipment = {\n"
		for equipment in EquipmentDatabase.get_assets():
			output += equipment.name + ",\n"
		output += "}\n"
		did_something = true

	if args.size() == 1 or args[1] == "players":
		output += "Players = {\n"
		# Single-player: list local player or nothing
		output += "}\n"
		did_something = true

	if not did_something:
		push_error("Usage: /list {prefabs,objects,reagents,dicks}")

func autocomplete(argument_index: int, arguments: Array, text: String) -> Array:
	if not CheatsProcessor.get_cheats_enabled():
		return []
	if argument_index != 1:
		return []

	var results := []
	for param in PARAMETERS:
		if param.to_lower().contains(text.to_lower()):
			results.append(param)
	return results
