extends ReagentConsumptionMetabolize
class_name MelonJuiceConsumption

## C# MelonJuiceConsumption: breast size grows by the metabolized amount.

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	ctx.genes.breast_size += ctx.amount_processed