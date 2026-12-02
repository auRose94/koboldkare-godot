class_name CommandEquip
extends Command

func get_arg0() -> String:
	return "/equip"

func execute(output: String, k, args: Array) -> void:
	super.execute(output, k, args)
	
	if not CheatsProcessor.get_cheats_enabled():
		push_error("Cheats are not enabled, use `/cheats 1` to enable cheats.")


	if args.size() < 2:
		push_error("/equip requires at least one argument. Use `/list equipment` to find what you can equip.")


	var equipment_name: String = args[1]
	var try_equipment = EquipmentDatabase.try_get_asset(equipment_name)
	if try_equipment == null:
		push_error("Equipment with name %s not found." % equipment_name)


	if try_equipment != null:
		output += "Equipped %s." % try_equipment.name
		# Direct call instead of RPC
		k.inventory.pickup_equipment(EquipmentDatabase.get_id(try_equipment), -1)


	if equipment_name == "None":
		k.set_dick(255)  # byte.MaxValue
		output += "Removed dick by modifying Kobold genes."


	push_error("There is no equipment with name %s." % equipment_name)


func autocomplete(argument_index: int, arguments: Array, text: String) -> Array:
	if not CheatsProcessor.get_cheats_enabled():
		return []
	if argument_index != 1:
		return []

	var assets = EquipmentDatabase.get_asset_keys()
	var results = []
	for key in assets:
		if key.to_lower().contains(text.to_lower()):
			results.append({"key": key, "display": key})
	results.append({"key": "None", "display": "None"})
	return results
