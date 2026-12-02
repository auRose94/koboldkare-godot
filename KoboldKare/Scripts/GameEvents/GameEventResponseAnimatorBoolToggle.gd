extends GameEventResponse
class_name GameEventResponseAnimatorBoolToggle

@export var targets: Array = []

func invoke(owner: Node) -> void:
	super.invoke(owner)
	for target in targets:
		if target != null and target is AnimationTree:
			var tree: AnimationTree = target
			if tree.has_method("get_parameter"):
				var current: Variant = tree.get_parameter("bool_name")
				tree.set_parameter("bool_name", not bool(current))
