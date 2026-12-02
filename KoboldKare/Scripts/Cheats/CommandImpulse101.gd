class_name CommandImpulse101
extends RefCounted

func get_arg0() -> String:
	return "/impulse101"

func execute(output: Array[String], k: Kobold, args: Array[String]) -> void:
	if args.size() != 1:
		output.append("Usage: /impulse101")
		return
	if not CheatsProcessor.get_cheats_enabled():
		output.append("Cheats are not enabled, use `/cheats 1` to enable cheats.")
		return

	var max_value: float = 99999.0
	var genes: KoboldGenes = k.get_genes()
	genes.max_energy = max_value
	genes.belly_size = max_value
	genes.metabolize_capacity_size = max_value
	k.set_genes(genes)
	k.set_energy(max_value / 2.0)
	output.append("Maximized stats.\n")
