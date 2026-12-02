extends Node
class_name ResetFloats

@export var grab_count: ScriptableFloat

var money: float = 0.0

func _ready():
	if grab_count != null:
		grab_count.deplete()
		grab_count.give(1.0)

func _enter_tree():
	pass
