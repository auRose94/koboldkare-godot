extends ModifyingReagentEffect
class_name MetabolizeCapacityReagentEffect

## Ported from Unity MetabolizeCapacityReagentEffect.cs. Scales the
## metabolize capacity by used_amount * multiplier, floored at the volume
## ALREADY metabolized (minimum 20) — capacity can never drop below the
## contents currently sitting in the metabolized stomach.

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: float CurrentUsedAmount = Mathf.Max(k.metabolizedContents.volume, 20f);
	#     genes.With(metabolizeCapacitySize:
	#         Mathf.Max(genes.metabolizeCapacitySize + usedAmount * Multiplier,
	#                    CurrentUsedAmount));
	var current_used_amount: float = 20.0
	if kobold != null and kobold.metabolized_contents != null:
		current_used_amount = maxf(kobold.metabolized_contents.get_volume(), 20.0)
	ctx.genes = ctx.genes.with({
		"metabolize_capacity_size": maxf(
			ctx.genes.metabolize_capacity_size + used_amount * multiplier,
			current_used_amount),
	})
