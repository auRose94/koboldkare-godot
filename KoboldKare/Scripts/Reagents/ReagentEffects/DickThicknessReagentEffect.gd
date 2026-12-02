extends ModifyingReagentEffect
class_name DickThicknessReagentEffect

## Ported from Unity DickThicknessReagentEffect.cs. Scales dick thickness by
## used_amount * multiplier, clamped to [0, 1].

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: genes.With(dickThickness:
	#     Mathf.Clamp(genes.dickThickness + usedAmount * Multiplier, 0f, 1f))
	ctx.genes = ctx.genes.with({
		"dick_thickness": clampf(ctx.genes.dick_thickness + used_amount * multiplier, 0.0, 1.0),
	})
