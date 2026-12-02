extends ModifyingReagentEffect
class_name BrightnessReagentEffect

## Ported from Unity BrightnessReagentEffect.cs. Shifts brightness by
## used_amount * multiplier, rounded UP to a whole step and clamped to
## [0, 255] (C# CeilToInt before the byte cast).

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: genes.With(brightness:
	#     (byte)Mathf.Clamp(Mathf.CeilToInt(
	#         genes.brightness + usedAmount * Multiplier), 0, 255))
	ctx.genes = ctx.genes.with({
		"brightness": clampi(ceili(ctx.genes.brightness + used_amount * multiplier), 0, 255),
	})
