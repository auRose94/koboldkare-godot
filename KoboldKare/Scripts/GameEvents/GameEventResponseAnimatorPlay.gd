extends GameEventResponse
class_name GameEventResponseAnimatorPlay

@export var targets: Array = []

func invoke(owner: Node) -> void:
	super.invoke(owner)
	for target in targets:
		if target != null and target is AnimationPlayer:
			(target as AnimationPlayer).play("animation_name")
