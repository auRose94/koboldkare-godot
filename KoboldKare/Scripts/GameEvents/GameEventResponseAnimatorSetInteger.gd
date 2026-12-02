class_name GameEventResponseAnimatorSetInteger
extends Resource

# Represents a target for setting an integer parameter on an AnimationTree.
# In Unity this was an Animator, but in Godot we use AnimationTree for parameter control.
@export var targets: Array[Dictionary] = []

func invoke(owner: Node) -> void:
	# In the original, base.Invoke(owner) was called; we omit it as there's no base.
	for target in targets:
		var animator = target.get("animator") as AnimationTree
		var param_name = target.get("param_name") as String
		var param_value = target.get("param_value") as int
		if animator and param_name:
			animator.set_parameter(param_name, param_value)
