extends Node

class_name Enemy

enum AIType { Generic }
var my_ai : int = AIType.Generic

enum AIStates { Sleep, Idle, Hunt, Flee }
var cur_ai_state : int = AIStates.Sleep

func _ready() -> void:
	# Initialization logic here
	pass