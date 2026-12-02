class_name CommandHelp
extends Command

func get_arg0() -> String:
	return "/help"

func execute(output: String, k, args: Array) -> void:
	super.execute(output, k, args)
	for command in CheatsProcessor.get_commands():
		output += command.get_arg0() + "\n"
		var desc = command.get_description()
		if desc != null and not desc.is_empty():
			output += "\t" + desc + "\n"

