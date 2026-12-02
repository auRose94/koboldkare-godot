extends ConsumptionDiscreteTrigger
class_name MilkedInstantlyConsumption

## C# MilkedInstantlyConsumption: each discrete trigger adds
## requiredCumulativeReagent to breast size and starts the milk routine
## (originally an RPC to all clients — TODO(rpc): broadcast later).

func on_trigger(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	ctx.genes = ctx.genes.with({"breast_size": ctx.genes.breast_size + required_cumulative_reagent})
	if k != null and k.has_method("milk_routine"):
		k.milk_routine()
	super.on_trigger(k, scriptable_reagent, ctx)