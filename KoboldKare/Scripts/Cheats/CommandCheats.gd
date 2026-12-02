extends RefCounted
class_name CommandCheats

# Static variable to hold the cheats enabled state (simplified from CheatsProcessor)
static var cheats_enabled: bool = false

func get_arg0() -> String:
	return "/cheats"

func execute(output: String, k: Node, args: Array) -> void:
	# Note: Network ownership check omitted for single-player.
	var was_cheats_enabled: bool = cheats_enabled
	
	if args.size() < 2:
		cheats_enabled = !was_cheats_enabled
		output += "Cheats enabled: %s -> %s\n" % [was_cheats_enabled, cheats_enabled]
		return
	
	# Try to parse the argument as an integer
	if args[1].is_valid_int():
		var value: int = int(args[1])
		cheats_enabled = value == 1
		output += "Cheats enabled: %s -> %s\n" % [was_cheats_enabled, cheats_enabled]
	else:
		output += "Failed to parse %s as an integer!\n" % args[1]
