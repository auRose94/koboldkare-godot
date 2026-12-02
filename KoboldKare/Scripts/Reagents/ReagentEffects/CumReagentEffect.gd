extends ReagentEffect
class_name CumReagentEffect

## Ported from Unity CumReagentEffect.cs. Forces the kobold to orgasm.
## C# sent k.photonView.RPC(nameof(Kobold.Cum), RpcTarget.All); the port
## calls the local @rpc-decorated Kobold.cum() (TODO(rpc): broadcast when
## multiplayer state sync lands — same approach as CumInstantlyConsumption).

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	if kobold != null and kobold.has_method("cum"):
		kobold.cum()
	else:
		push_warning("CumReagentEffect: kobold has no cum() method; orgasm skipped.")
