extends ReagentConsumptionEvent
class_name ConsumptionDiscreteTrigger

## Ported from Unity ConsumptionDiscreteTrigger.cs.
## Fires on_trigger() each time the reagent's cumulative consumed volume crosses
## another `required_cumulative_reagent` multiple, at most `maximum_trigger_count`
## crossings (-1 = unlimited).

@export var required_cumulative_reagent: float = 5.0
@export var maximum_trigger_count: int = 1

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	var reagent_id := ReagentDatabase.get_id(scriptable_reagent)
	var volume_before: float = ctx.reagent_memory.get_volume_of(reagent_id)
	ctx.reagent_memory.add_mix(scriptable_reagent.get_reagent(ctx.amount_processed))
	var new_volume: float = ctx.reagent_memory.get_volume_of(reagent_id)
	var diff: float = new_volume - volume_before
	var start: float = fposmod(volume_before, required_cumulative_reagent)
	var trigger_count: int = floori((start + diff) / required_cumulative_reagent)
	if maximum_trigger_count != -1 and not (new_volume < (maximum_trigger_count + 1) * required_cumulative_reagent):
		return
	for i in range(trigger_count):
		on_trigger(k, scriptable_reagent, ctx)

func on_trigger(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	pass
