extends ConsumptionDiscreteTrigger
class_name CustomConsumptionDiscreteTrigger

## C# CustomConsumptionDiscreteTrigger: each trigger applies every effect in
## `effects` with usedAmount = required_cumulative_reagent (modding path —
## base-game reagents don't use this).

@export var effects: Array = []

func on_trigger(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	for effect in effects:
		if effect != null and effect.has_method("apply"):
			effect.apply(k, required_cumulative_reagent, ctx)
	super.on_trigger(k, scriptable_reagent, ctx)

func on_validate() -> void:
	super.on_validate()
	for effect in effects:
		if effect != null and effect.has_method("on_validate"):
			effect.on_validate()