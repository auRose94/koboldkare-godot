extends RefCounted
class_name IAnimationStationSet

# Interface for animation station sets.
# In Godot 4, we use a base class with virtual methods to define the interface.
# The original PhotonView property is omitted for single-player Godot.

func get_animation_stations() -> Array:
	# Override in derived classes.
	return []
