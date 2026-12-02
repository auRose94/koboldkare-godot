extends ReagentConsumptionMetabolize
class_name MushBallShrinkConsumption

## C# MushBallShrinkConsumption: ball size shrinks by the metabolized amount, floor 0.

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	ctx.genes.ball_size = maxf(ctx.genes.ball_size - ctx.amount_processed, 0.0)