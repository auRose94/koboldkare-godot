extends ObjectiveWithSpaceBeam
class_name PurchaseMachineObjective
## PurchaseMachineObjective — ported from C# PurchaseMachineObjective.cs
## Complete when the construction contract for `target_machine` is purchased.

@export var description: String = ""
@export var target_machine: UsableMachine

func register() -> void:
	super.register()
	ConstructionContract.add_purchased_listener(_on_contract_sold)

func unregister() -> void:
	ConstructionContract.remove_purchased_listener(_on_contract_sold)
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	trigger_complete()

func _on_contract_sold(contract: Node) -> void:
	if contract is MachineConstructionContract and target_machine != null and contract.get_machines().has(target_machine):
		ObjectiveManager.network_advance(DragonMailObjective.node_position(target_machine), str(contract.get_instance_id()))

func get_text_body() -> String:
	return description
