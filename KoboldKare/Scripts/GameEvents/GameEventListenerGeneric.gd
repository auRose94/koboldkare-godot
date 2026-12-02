extends Node

signal event_raised(event_data)

func on_event_raised(event_data) -> void:
	event_raised.emit(event_data)
