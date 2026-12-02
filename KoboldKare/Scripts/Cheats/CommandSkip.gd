extends Command

# CommandSkip: /skip - Skips the current objective or multiple objectives.

func get_arg0() -> String:
	return "/skip"

func execute(output: String, k, args: Array) -> void:
	# Call base implementation if needed (uncomment if base has logic)
	# super.execute(output, k, args)

	if not CheatsProcessor.get_cheats_enabled():
		output += "Cheats are not enabled, use `/cheats 1` to enable cheats.\n"
		return

	match args.size():
		1:
			output += "Skipped objective.\n"
			ObjectiveManager.skip_objective()
		2:
			var skip_count_str: String = args[1]
			if not skip_count_str.is_valid_int():
				output += "Usage: /skip [int]\n"
				return
			var skip_count: int = skip_count_str.to_int()
			for i in range(skip_count):
				ObjectiveManager.skip_objective()
			output += "Skipped %d objectives.\n" % skip_count
		_:
			output += "Usage: /skip [int]\n"
