extends ModifyingReagentEffect
class_name ConversionReagentEffect

## Ported from Unity ConversionReagentEffect.cs. Converts the digested
## amount into a different reagent — used_amount * multiplier of
## convert_to_reagent is added back into the belly via ctx.add_back.

@export var convert_to_reagent: ScriptableReagent

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	# C#: addBack.AddMix(ConvertToReagent.GetReagent(usedAmount * Multiplier));
	if convert_to_reagent == null:
		push_warning("ConversionReagentEffect: no convert_to_reagent assigned; digested amount converted to nothing.")
		return
	ctx.add_back.add_mix(convert_to_reagent.get_reagent(used_amount * multiplier))

func on_validate() -> void:
	super.on_validate()
	# C# ConversionReagentEffect.OnValidate: stricter than the base — ANY
	# non-positive multiplier (not just exactly 0) snaps to 0.1.
	if multiplier <= 0.0:
		multiplier = 0.1
