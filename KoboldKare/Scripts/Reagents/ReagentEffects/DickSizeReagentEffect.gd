extends ModifyingReagentEffect
class_name DickSizeReagentEffect

## Ported from Unity DickSizeReagentEffect.cs. Scales dick size by
## used_amount * multiplier, floored at 0.2 (dicks can shrink, but not to
## nothing — unlike breast/ball size the floor here is 0.2, not 0).

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: genes.With(dickSize: Mathf.Max(genes.dickSize + usedAmount * Multiplier, 0.2f))
	ctx.genes = ctx.genes.with({
		"dick_size": maxf(ctx.genes.dick_size + used_amount * multiplier, 0.2),
	})
