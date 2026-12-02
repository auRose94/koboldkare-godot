extends RefCounted
## Interface for objects that can receive freeze events from a Kobold.
## To implement this interface, inherit from this class and override the methods.

func OnFreeze(k) -> void:
	# Override this method to handle freeze start.
	push_error("OnFreeze() not implemented")
	return

func OnEndFreeze() -> void:
	# Override this method to handle freeze end.
	push_error("OnEndFreeze() not implemented")
	return
