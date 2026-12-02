extends ModifyingReagentEffect
class_name BaseSizeReagentEffect

## Ported from Unity BaseSizeReagentEffect.cs. Scales the body base size by
## used_amount * multiplier, floored at zero (can never shrink below 0).

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: genes.With(baseSize: Mathf.Max(genes.baseSize + usedAmount * Multiplier, 0f))
	ctx.genes = ctx.genes.with({
		"base_size": maxf(ctx.genes.base_size + used_amount * multiplier, 0.0),
	})
