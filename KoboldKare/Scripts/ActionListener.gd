extends Node
class_name ActionListener

@export var action_name : String = ""
@export var on_performed_responses : Array[Callable] = []

func _ready() -> void:
	pass
	
func _enter_tree() -> void:
	pass

func _exit_tree() -> void:
	pass

func _process(delta: float) -> void:
	if Input.is_action_just_pressed(action_name):
		for callback in on_performed_responses:
			if callback and callback is Callable:
				callback.call(self)

func _on_action_performed() -> void:
	emit_signal("on_performed")