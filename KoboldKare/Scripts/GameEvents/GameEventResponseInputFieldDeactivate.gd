extends GameEventResponse
class_name GameEventResponseInputFieldDeactivate

@export var target: LineEdit

func invoke(owner: Node) -> void:
	super.invoke(owner)
	if target:
		target.release_focus()
