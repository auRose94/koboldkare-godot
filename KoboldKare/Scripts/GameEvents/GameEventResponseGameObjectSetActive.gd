extends GameEventResponse

var targets: Array[Node] = []
var active: bool = false

func invoke(owner: Node) -> void:
	super.invoke(owner)
	for target in targets:
		target.visible = active
		target.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
