extends ReagentConsumptionEvent
class_name RetainConsumption

## C# RetainConsumption: nothing is digested — amountProcessed forced to 0
## (so calories apply as 0 too); the reagent stays in the belly.

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	ctx.amount_processed = 0.0
	super.on_consume(k, scriptable_reagent, ctx)