extends Node

class_name GameEventResponseAnimatorTrigger

@export var targets: Array = []  # Each element is a Dictionary with "animator" (AnimationPlayer) and "trigger_name" (String)

func invoke(owner: Node) -> void:
	for target in targets:
		var animator = target.get("animator")
		var trigger_name = target.get("trigger_name")
		if animator and trigger_name:
			animator.play(trigger_name)
