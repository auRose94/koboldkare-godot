extends GameEventResponse
class_name GameEventResponseBucketFireComplete

@export var targets: Array[Node] = []

func invoke(owner: Node) -> void:
	for target in targets:
		if target.has_method("on_fire_complete"):
			target.on_fire_complete()
