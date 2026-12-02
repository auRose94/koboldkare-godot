class_name GameEventGeneric
extends Resource

signal event_triggered(data)

func raise_event(data = null) -> void:
	event_triggered.emit(data)
