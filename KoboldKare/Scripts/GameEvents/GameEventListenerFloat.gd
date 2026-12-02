extends Node
class_name GameEventListenerFloat

# Signal emitted when a float event is triggered
signal float_event_triggered(value: float)

func _ready():
	# Connect to any event system here if needed
	pass

# Called when the event is raised
func on_float_event(value: float):
	emit_signal("float_event_triggered", value)
