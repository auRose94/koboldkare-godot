extends RefCounted
class_name IValuedGood

# Interface for goods that have a monetary value.
# In Godot, interfaces are simulated with a base class that defines the required methods.
func get_worth() -> float:
	return 0.0
