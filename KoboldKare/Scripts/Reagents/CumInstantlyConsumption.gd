extends ConsumptionDiscreteTrigger
class_name CumInstantlyConsumption

## C# CumInstantlyConsumption: each discrete trigger adds
## requiredCumulativeReagent to ball size and forces the kobold to orgasm
## (originally an RPC to all clients — the port calls the local Kobold method;
## TODO(rpc): broadcast when multiplayer state sync lands).

func on_trigger(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	ctx.genes = ctx.genes.with({"ball_size": ctx.genes.ball_size + required_cumulative_reagent})
	if k != null and k.has_method("cum"):
		k.cum()
	super.on_trigger(k, scriptable_reagent, ctx)