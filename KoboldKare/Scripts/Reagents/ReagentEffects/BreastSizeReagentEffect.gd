extends ModifyingReagentEffect
class_name BreastSizeReagentEffect

## Ported from Unity BreastSizeReagentEffect.cs. Scales breast size by
## used_amount * multiplier, floored at zero (can never shrink below 0).

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: genes.With(breastSize: Mathf.Max(genes.breastSize + usedAmount * Multiplier, 0f))
	ctx.genes = ctx.genes.with({
		"breast_size": maxf(ctx.genes.breast_size + used_amount * multiplier, 0.0),
	})
