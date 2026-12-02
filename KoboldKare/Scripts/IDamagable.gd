class_name IDamagable
extends RefCounted

# Interface for damageable objects.
# In Godot, interfaces are simulated via inheritance and method overrides.

func get_health() -> float:
	return 0.0

func damage(amount: float) -> void:
	pass

func heal(amount: float) -> void:
	pass

# PhotonView not available in Godot; returns null for single-player.
func get_photon_view():
	return null
