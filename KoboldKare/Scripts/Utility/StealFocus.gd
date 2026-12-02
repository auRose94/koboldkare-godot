extends Node
## Port of Unity StealFocus: waits 0.1 s (real time) then selects the Selectable
## on the same GameObject. Unity puts StealFocus next to its Button; in Godot
## one node carries one script, so this node is a CHILD of the button and
## selects its parent.

@onready var _selectable: Control = get_parent() as Control


func _ready() -> void:
	await get_tree().create_timer(0.1).timeout
	if _selectable != null and is_instance_valid(_selectable):
		_selectable.grab_focus()
