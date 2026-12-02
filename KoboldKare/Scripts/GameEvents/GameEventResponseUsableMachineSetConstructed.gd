extends GameEventResponse
class_name GameEventResponseUsableMachineSetConstructed

@export var targets: Array = []

func invoke(owner: Node) -> void:
	super.invoke(owner)
	for target in targets:
		if target != null and target.has_method("set_constructed"):
			target.set_constructed(true)
