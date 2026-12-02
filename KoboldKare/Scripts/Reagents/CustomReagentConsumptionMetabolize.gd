extends ReagentConsumptionMetabolize
class_name CustomReagentConsumptionMetabolize

## C# CustomReagentConsumptionMetabolize: metabolize-capped calories first,
## then every effect with usedAmount = the capped amount (modding path).

@export var effects: Array = []

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	for effect in effects:
		if effect != null and effect.has_method("apply"):
			effect.apply(k, ctx.amount_processed, ctx)

func on_validate() -> void:
	super.on_validate()
	for effect in effects:
		if effect != null and effect.has_method("on_validate"):
			effect.on_validate()