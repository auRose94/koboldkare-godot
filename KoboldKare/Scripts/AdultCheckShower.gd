extends Node

class_name AdultCheckShower

@export var should_show : ScriptableFloat

func _ready() -> void:
	if should_show.value == 0:
		set_process(false)
	should_show.set_value(0)