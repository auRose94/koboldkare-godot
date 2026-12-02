extends ModifyingReagentEffect
class_name BellySizeReagentEffect

## Ported from Unity BellySizeReagentEffect.cs. Scales belly size by
## used_amount * multiplier, floored at the kobold's CURRENT belly volume
## (minimum 20) — the belly can never be smaller than what's in it.

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: float CurrentUsedAmount = Mathf.Max(k.bellyContainer.volume, 20f);
	#     genes.With(bellySize: Mathf.Max(genes.bellySize + usedAmount * Multiplier,
	#                                     CurrentUsedAmount));
	var current_used_amount: float = 20.0
	if kobold != null and kobold.belly_container != null:
		current_used_amount = maxf(kobold.belly_container.volume(), 20.0)
	ctx.genes = ctx.genes.with({
		"belly_size": maxf(ctx.genes.belly_size + used_amount * multiplier, current_used_amount),
	})
