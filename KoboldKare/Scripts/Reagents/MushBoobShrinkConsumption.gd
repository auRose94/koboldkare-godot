extends ReagentConsumptionMetabolize
class_name MushBoobShrinkConsumption

## C# MushBoobShrinkConsumption: breast size shrinks 2.2x the metabolized
## amount, floor 0.

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	ctx.genes.breast_size = maxf(ctx.genes.breast_size - ctx.amount_processed * 2.2, 0.0)