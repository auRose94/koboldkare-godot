extends ReagentConsumptionMetabolize
class_name MushDickShrinkConsumption

## C# MushDickShrinkConsumption: dick size shrinks by the metabolized amount, floor 0.

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	ctx.genes.dick_size = maxf(ctx.genes.dick_size - ctx.amount_processed, 0.0)