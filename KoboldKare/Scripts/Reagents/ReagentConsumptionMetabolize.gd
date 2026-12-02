extends ReagentConsumptionEvent
class_name ReagentConsumptionMetabolize

## C# ReagentConsumptionMetabolize: caps amountProcessed to the kobold's free
## metabolized-contents space, moves that much into metabolized_contents, then
## applies calories on the capped amount.

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	var space_available: float = k.metabolized_contents.get_max_volume() - k.metabolized_contents.get_volume()
	var mix_amount: float = minf(space_available, ctx.amount_processed)
	k.metabolized_contents.add_mix(scriptable_reagent.get_reagent(mix_amount))
	ctx.amount_processed = mix_amount
	super.on_consume(k, scriptable_reagent, ctx)