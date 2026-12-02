extends ReagentConsumptionMetabolize
class_name MushroomConsumption

## C# MushroomConsumption: after the metabolize cap, shrink every body size by
## 20% of the metabolized amount (floors: base 0, balls 0, dick 0.2, fat -2,
## breasts 0) and drain saturation 6x faster.

func on_consume(k, scriptable_reagent, ctx: ReagentConsumptionContext) -> void:
	super.on_consume(k, scriptable_reagent, ctx)
	var g := ctx.genes
	g.base_size = maxf(g.base_size - ctx.amount_processed * 0.2, 0.0)
	g.ball_size = maxf(g.ball_size - ctx.amount_processed * 0.2, 0.0)
	g.dick_size = maxf(g.dick_size - ctx.amount_processed * 0.2, 0.2)
	g.fat_size = maxf(g.fat_size - ctx.amount_processed * 0.2, -2.0)
	g.breast_size = maxf(g.breast_size - ctx.amount_processed * 0.2, 0.0)
	g.saturation = clampi(g.saturation - ceili(ctx.amount_processed * 6.0), 0, 255)