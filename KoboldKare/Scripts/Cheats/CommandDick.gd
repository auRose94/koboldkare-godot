class_name CommandDick
extends RefCounted

# Command to set a kobold's dick via cheats.
# Ported from Unity C# to Godot 4 GDScript.

const UNEQUIP_ID = 0

class CheatException extends RefCounted:
	var message: String
	func _init(msg: String) -> void:
		message = msg

func get_arg0() -> String:
	return "/dick"

func execute(output: String, k, args: Array) -> void:
	# Call base execute if needed (omitted for simplicity)
	if not CheatsProcessor.get_cheats_enabled():
		push_error("Cheats are not enabled, use `/cheats 1` to enable cheats.")
	if args.size() != 2:
		push_error("Usage: /dick <index or name>.")
	var infos = GameManager.get_penis_database().get_valid_prefab_reference_infos()
	if args[1].is_valid_int():
		var dick_id = int(args[1])
		set_dick_by_id(output, k, infos, dick_id)
	else:
		set_dick_by_name(output, k, infos, args)


func autocomplete(argument_index: int, arguments: Array, text: String) -> Array:
	if not CheatsProcessor.get_cheats_enabled():
		return []
	if argument_index != 1:
		return []
	var infos = GameManager.get_penis_database().get_valid_prefab_reference_infos()
	var results = []
	for info in infos:
		if info.get_key().to_lower().contains(text.to_lower()):
			results.append(info.get_key())
	return results

func set_dick(k: Kobold, dick_id: int, output: String, chat_message: String) -> void:
	k.set_dick_rpc(dick_id)  # Local call, no networking
	output += chat_message + "\n"

func set_dick_by_id(output: String, k: Kobold, infos: Array, dick_id: int) -> void:
	if dick_id != UNEQUIP_ID:
		if dick_id < UNEQUIP_ID or dick_id > infos.size():
			push_error("Dick ID is invalid, must be either %d or maximum %d." % [UNEQUIP_ID, infos.size()])
		set_dick(k, dick_id, output, "Set dick to " + infos[dick_id - 1].get_key() + ".")
	else:
		set_dick(k, dick_id, output, "Set dick to None.")

func set_dick_by_name(output: String, k: Kobold, infos: Array, args: Array) -> void:
	for i in range(infos.size()):
		if infos[i].get_key() == args[1]:
			var dick_id = i + 1
			set_dick(k, dick_id, output, "Set dick to " + args[1] + ".")
			return
	push_error("Couldn't find dick with name " + args[1] + ".")
