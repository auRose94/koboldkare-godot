extends ReagentConsumptionEvent
class_name CumConsumption

## C# CumConsumption: calories first, then 4x the consumed cum volume comes
## back as egg reagent into addBack (it accumulates until it becomes an egg).

@export var egg_reagent: ScriptableReagent

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	if egg_reagent == null:
		push_warning("CumConsumption: no egg reagent assigned; cum converts to nothing.")
		return
	ctx.add_back.add_mix(egg_reagent.get_reagent(ctx.amount_processed * 4.0))