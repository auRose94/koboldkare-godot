extends ModifyingReagentEffect
class_name MaxEnergyReagentEffect

## Ported from Unity MaxEnergyReagentEffect.cs. Shifts the max energy by
## used_amount * multiplier, clamped to [5, 255]. NOTE: unlike the color
## genes this one is NOT ceil'd to whole steps in C# (no CeilToInt) — the
## fractional value is kept.

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: genes.With(maxEnergy:
	#     (byte)Mathf.Clamp(genes.maxEnergy + usedAmount * Multiplier, 5f, 255f))
	ctx.genes = ctx.genes.with({
		"max_energy": clampf(ctx.genes.max_energy + used_amount * multiplier, 5.0, 255.0),
	})
