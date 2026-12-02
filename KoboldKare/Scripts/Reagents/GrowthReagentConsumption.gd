extends ReagentConsumptionMetabolize
class_name GrowthReagentConsumption

## C# GrowthReagentConsumption: after the metabolize cap, grow base size by the
## metabolized amount.

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	ctx.genes.base_size += ctx.amount_processed