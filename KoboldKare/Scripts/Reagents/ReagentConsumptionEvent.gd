extends Resource
class_name ReagentConsumptionEvent

## Contract (docs/CALLING_CONTRACT.md):
##   func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void
## with all C# `ref` state living on ctx (amount_processed, reagent_memory,
## add_back, genes, energy). Chain super calls with the SAME ctx.
## Extends Resource so it can live in ScriptableReagent.reagent_consumption_event
## (C# keeps it as a serialized plain class; Godot needs a Resource for that slot).

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	# C# ReagentConsumptionEvent.OnConsume: energy += amountProcessed * GetCalories()
	ctx.energy += ctx.amount_processed * scriptable_reagent.get_calories()

func on_validate() -> void:
	pass
