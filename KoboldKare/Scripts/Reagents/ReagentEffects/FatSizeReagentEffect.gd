extends ModifyingReagentEffect
class_name FatSizeReagentEffect

## Ported from Unity FatSizeReagentEffect.cs. Scales fat by
## used_amount * multiplier, floored at -2 (negative fat = skinny).

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: genes.With(fatSize: Mathf.Max(genes.fatSize + usedAmount * Multiplier, -2f))
	ctx.genes = ctx.genes.with({
		"fat_size": maxf(ctx.genes.fat_size + used_amount * multiplier, -2.0),
	})
