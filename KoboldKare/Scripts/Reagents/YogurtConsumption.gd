extends ReagentConsumptionEvent
class_name YogurtConsumption

## C# YogurtConsumption: max 30 volume of yogurt digested per kobold
## (lifetime, tracked via reagentMemory); each digested unit permanently
## raises metabolize capacity.

@export var max_per_generation: float = 30.0

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	var allowed_mix: float = max_per_generation - ctx.reagent_memory.get_volume_of(scriptable_reagent)
	var mix_amount: float = minf(ctx.amount_processed, allowed_mix)
	ctx.reagent_memory.add_mix(scriptable_reagent.get_reagent(mix_amount))
	ctx.genes.metabolize_capacity_size += mix_amount
	ctx.amount_processed = mix_amount
	super.on_consume(k, scriptable_reagent, ctx)