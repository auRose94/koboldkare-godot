extends ReagentConsumptionMetabolize
class_name EggplantJuiceConsumption

## C# EggplantJuiceConsumption: dick size grows by the metabolized amount.

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	ctx.genes.dick_size += ctx.amount_processed