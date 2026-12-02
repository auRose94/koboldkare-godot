extends ReagentConsumptionMetabolize
class_name PineappleJuiceConsumption

## C# PineappleJuiceConsumption: ball size grows by the metabolized amount
## (via With — new genes instance).

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	ctx.genes = ctx.genes.with({"ball_size": ctx.genes.ball_size + ctx.amount_processed})