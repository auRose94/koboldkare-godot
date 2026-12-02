extends Node
class_name UnityEventOnStart

@export var on_start: Signal
@export var game_event_response: Array = []

func _ready() -> void:
	for response in game_event_response:
		if response != null and response.has_method("invoke"):
			response.invoke(self)
