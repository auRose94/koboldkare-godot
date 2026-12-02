extends ReagentEffect
class_name LactateReagentEffect

## Ported from Unity LactateReagentEffect.cs. Starts the kobold's milking
## routine. C# sent k.photonView.RPC(nameof(Kobold.MilkRoutine),
## RpcTarget.All); the port calls the local @rpc-decorated
## Kobold.milk_routine() (TODO(rpc): broadcast when multiplayer state sync
## lands — same approach as MilkedInstantlyConsumption).

func apply(kobold, used_amount: float, ctx: ReagentConsumptionContext) -> void:
	if kobold != null and kobold.has_method("milk_routine"):
		kobold.milk_routine()
	else:
		push_warning("LactateReagentEffect: kobold has no milk_routine() method; milking skipped.")
