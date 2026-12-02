extends ModifyingReagentEffect
class_name GrabCountReagentEffect

## Ported from Unity GrabCountReagentEffect.cs. Shifts the number of grab
## slots by used_amount * multiplier, rounded UP to a whole step and clamped
## to [1, 255] (minimum one hand; C# CeilToInt before the byte cast).

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: genes.With(grabCount:
	#     (byte)Mathf.Clamp(Mathf.CeilToInt(
	#         genes.grabCount + usedAmount * Multiplier), 1, 255))
	ctx.genes = ctx.genes.with({
		"grab_count": clampi(ceili(ctx.genes.grab_count + used_amount * multiplier), 1, 255),
	})
