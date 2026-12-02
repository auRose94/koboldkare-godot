extends Node

@export var targets: Array[Node] = []
@export var enabled: bool = true

func invoke(owner: Node) -> void:
	# Base invoke would be called here if a base class existed.
	for target in targets:
		if target:
			target.process_mode = Node.PROCESS_MODE_DISABLED if not enabled else Node.PROCESS_MODE_INHERIT
