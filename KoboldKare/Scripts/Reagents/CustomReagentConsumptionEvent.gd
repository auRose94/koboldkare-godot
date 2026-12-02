extends ReagentConsumptionEvent
class_name CustomReagentConsumptionEvent

## C# CustomReagentConsumptionEvent: applies every effect with
## usedAmount = amountProcessed, then calories (modding path).

@export var effects: Array = []

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	for effect in effects:
		if effect != null and effect.has_method("apply"):
			effect.apply(k, ctx.amount_processed, ctx)
	super.on_consume(k, scriptable_reagent, ctx)

func on_validate() -> void:
	super.on_validate()
	for effect in effects:
		if effect != null and effect.has_method("on_validate"):
			effect.on_validate()