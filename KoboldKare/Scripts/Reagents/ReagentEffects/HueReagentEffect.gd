extends ModifyingReagentEffect
class_name HueReagentEffect

## Ported from Unity HueReagentEffect.cs. Rotates body AND clothing hue by
## used_amount * multiplier around the 0-255 wheel (wraps on overflow and
## underflow), rounded UP to a whole step.

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C# HueReagentEffect.cs: (value + usedAmount * Multiplier) % 255f, +255
	# when negative, then (byte)Mathf.CeilToInt(...). `& 0xFF` reproduces the
	# C# unchecked byte truncation (it is an identity in the normal range).
	var output: float = fmod(ctx.genes.hue + used_amount * multiplier, 255.0)
	if output < 0.0:
		output += 255.0
	var clothing_hue: float = fmod(ctx.genes.clothing_hue + used_amount * multiplier, 255.0)
	if clothing_hue < 0.0:
		# Upstream bug kept for parity: the C# adds 255 to `output` here,
		# NOT to `clothingHue` (HueReagentEffect.cs Apply). So a deeply
		# negative shift leaves clothingHue negative (byte-wrapping below)
		# and bumps output a second time.
		output += 255.0
	ctx.genes = ctx.genes.with({
		"hue": ceili(output) & 0xFF,
		"clothing_hue": ceili(clothing_hue) & 0xFF,
	})
