extends ModifyingReagentEffect
class_name BallSizeReagentEffect

## Ported from Unity BallSizeReagentEffect.cs. Scales ball size by
## used_amount * multiplier, floored at zero (can never shrink below 0).

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: genes.With(ballSize: Mathf.Max(genes.ballSize + usedAmount * Multiplier, 0f))
	ctx.genes = ctx.genes.with({
		"ball_size": maxf(ctx.genes.ball_size + used_amount * multiplier, 0.0),
	})
