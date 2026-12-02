extends ReagentEffect
class_name ModifyingReagentEffect

## Ported from Unity ModifyingReagentEffect.cs. Base for effects scaled by a
## multiplier; subclasses read `multiplier` inside apply().

@export var multiplier: float = 1.0

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	push_error("ModifyingReagentEffect.apply() must be overridden in subclass.")

func on_validate() -> void:
	super.on_validate()
	if multiplier == 0.0:
		multiplier = 0.1
