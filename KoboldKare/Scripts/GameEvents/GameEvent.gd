extends Resource
class_name GameEvent

signal raised(value: Variant)

var last_invoke_value: Variant

func add_listener(listener: Callable) -> void:
	raised.connect(listener)

func remove_listener(listener: Callable) -> void:
	raised.disconnect(listener)

func get_last_invoke_value() -> Variant:
	return last_invoke_value

func raise(arg: Variant) -> void:
	last_invoke_value = arg
	raised.emit(arg)
