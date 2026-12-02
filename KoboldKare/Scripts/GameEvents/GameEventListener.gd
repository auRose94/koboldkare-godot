class_name GameEventListener
extends Node

# Inner class (simplified from ScriptableObject)
class EventRef:
	extends Resource
	signal raised(value: Variant)
	
	func add_listener(callable: Callable) -> void:
		raised.connect(callable)
	
	func remove_listener(callable: Callable) -> void:
		raised.disconnect(callable)

# Inner class (base class)
class ResponseRef:
	extends RefCounted
	func invoke(listener: Node) -> void:
		pass

@export var event: Resource
@export var responses: Array = []

func _ready() -> void:
	if event:
		event.add_listener(OnEventRaised)

func _exit_tree() -> void:
	if event:
		event.remove_listener(OnEventRaised)

func OnEventRaised(value: Variant) -> void:
	if is_inside_tree():
		for response in responses:
			if response:
				response.invoke(self)
