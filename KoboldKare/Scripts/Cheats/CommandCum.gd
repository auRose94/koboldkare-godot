class_name CommandCum
extends Command

func get_arg0() -> String:
	return "/cum"

func execute(output: String, k, args: Array) -> void:
	super.execute(output, k, args)
	if not CheatsProcessor.get_cheats_enabled():
		push_error("Cheats are not enabled, use `/cheats 1` to enable cheats.")

	match args.size():
		1:
			k.cum()
		2:
			var genes = k.get_genes()
			var initial_ball_size = genes.ball_size
			if not args[1].is_valid_float():
				push_error("Usage: /cum <ballSize> ; /cum")
			var new_ball_size = float(args[1])
			genes.ball_size = new_ball_size
			k.set_genes(genes)
			k.cum()
			genes.ball_size = initial_ball_size
			k.set_genes(genes)
		_:
			push_error("Usage: /cum <ballSize> ; /cum")
