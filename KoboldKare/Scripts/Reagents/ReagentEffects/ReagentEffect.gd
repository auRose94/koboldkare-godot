extends RefCounted
class_name ReagentEffect

## Abstract base for reagent effects. Contract (docs/CALLING_CONTRACT.md):
##   func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void
## C# Apply(Kobold k, float usedAmount, ref KoboldGenes genes,
##          ref ReagentContents addBack, ref float energy) maps to ctx.genes /
## ctx.add_back / ctx.energy. Write back with field assignment:
##   ctx.genes = ctx.genes.with({"breast_size": ...})
##   ctx.energy += ...

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	push_error("ReagentEffect.apply() must be overridden in subclass.")

func on_validate() -> void:
	pass
