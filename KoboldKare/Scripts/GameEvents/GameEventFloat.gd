extends Resource
class_name GameEventFloat

signal event_raised(value: float)

func raise_event(value: float) -> void:
	event_raised.emit(value)
