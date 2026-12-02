extends GameEventResponse
class_name GameEventResponseInputFieldActivate

@export var target: LineEdit

func invoke(owner: Node) -> void:
	super.invoke(owner)
	if target:
		target.grab_focus()
