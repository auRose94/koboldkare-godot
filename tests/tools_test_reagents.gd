extends Node

## One-shot smoke test for the reagent pipeline spine. Run as a scene so the
## autoloads (GameManager) exist:
##   godot --headless --path . res://tests/tools_test_reagents.tscn

func _ready() -> void:
	var assets: Array = ReagentDatabase.get_assets()
	print("reagents loaded: ", assets.size())
	for i in range(assets.size()):
		var r = assets[i]
		var ev = r.get_consumption_event()
		print("  id=%02d %-24s cal=%.3f hl=%.1f event=%s" % [
			i, r.resource_name, r.get_calories(), r.get_metabolization_half_life(),
			ev.get_script().resource_path.get_file() if ev != null else "<null>"])
	var love = ReagentDatabase.try_get_asset("Love")
	print("Love id = ", ReagentDatabase.get_id(love), " (alphabetical index)")
	var cum = ReagentDatabase.try_get_asset("Cum")
	var cum_ev = cum.get_consumption_event()
	print("Cum event = ", cum_ev.get_script().resource_path.get_file() if cum_ev != null else "<null>",
		" egg_reagent = ", cum_ev.egg_reagent.resource_name if cum_ev != null and cum_ev.egg_reagent != null else "<null>")
	var eggplant = ReagentDatabase.try_get_asset("EggplantJuice")
	var ev = eggplant.get_consumption_event()
	print("EggplantJuice event = ", ev.get_script().resource_path.get_file() if ev != null else "<null>")
	var reactions: Array = ReactionsDatabase.get_assets()
	print("reactions loaded: ", reactions.size())
	for reaction in reactions:
		var names := []
		for ra in reaction.reactants:
			names.append(ra.reactant.resource_name)
		var prods := []
		for pr in reaction.products:
			prods.append(pr.reactant.resource_name)
		print("  ", reaction.resource_name, ": ", names, " -> ", prods)
	# A real consumption pass through the contract:
	var contents := ReagentContents.new()
	contents.add_mix_id(ReagentDatabase.get_id(love), 3.0)
	var ctx := ReagentConsumptionContext.new()
	ctx.kobold = null
	ctx.scriptable_reagent = love
	ctx.amount_processed = 3.0
	ctx.reagent_memory = ReagentContents.new()
	ctx.add_back = ReagentContents.new()
	ctx.genes = null
	ctx.energy = 1.0
	love.get_consumption_event().on_consume(null, love, ctx)
	print("Love consumed: energy 1.0 -> ", ctx.energy, " (Love calories are 0 in the source data; expect 1.0)")
	get_tree().quit(0)
