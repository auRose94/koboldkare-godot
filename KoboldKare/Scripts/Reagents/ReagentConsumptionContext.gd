extends RefCounted
class_name ReagentConsumptionContext

## THE calling contract for the reagent pipeline (see docs/CALLING_CONTRACT.md).
##
## C# originals pass multiple `ref` parameters through the consumption chain:
##   ReagentConsumptionEvent.OnConsume(Kobold k, ScriptableReagent reagent,
##       ref float amountProcessed, ref ReagentContents reagentMemory,
##       ref ReagentContents addBack, ref KoboldGenes genes, ref float energy)
##   ReagentEffect.Apply(Kobold k, float usedAmount,
##       ref KoboldGenes genes, ref ReagentContents addBack, ref float energy)
##
## GDScript has no `ref`, so this object is the shared mutable bag. Rules:
##   - kobold / scriptable_reagent are set by the caller each invocation.
##   - Mutate the float fields in place: ctx.energy += ..., ctx.amount_processed = ...
##   - REPLACE object fields, don't rebuild locally: ctx.genes = ctx.genes.with({...})
##     (KoboldGenes.With returns a new instance; assigning the field is the ref write-back).
##   - Never swap the context object itself for a new one mid-chain; subclasses
##     calling super.on_consume(k, reagent, ctx) must pass the same ctx through.

var kobold: Kobold
var scriptable_reagent: ScriptableReagent
var amount_processed: float = 0.0
var reagent_memory: ReagentContents
var add_back: ReagentContents
var genes: KoboldGenes
var energy: float = 0.0
