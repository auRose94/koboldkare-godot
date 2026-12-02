extends ModifyingReagentEffect
class_name SaturationReagentEffect

## Ported from Unity SaturationReagentEffect.cs. Shifts saturation by
## used_amount * multiplier, rounded UP to a whole step and clamped to
## [0, 255] (C# CeilToInt before the byte cast).

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: genes.With(saturation:
	#     (byte)Mathf.Clamp(Mathf.CeilToInt(
	#         genes.saturation + usedAmount * Multiplier), 0, 255))
	ctx.genes = ctx.genes.with({
		"saturation": clampi(ceili(ctx.genes.saturation + used_amount * multiplier), 0, 255),
	})
