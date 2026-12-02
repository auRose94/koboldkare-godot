extends Node3D
class_name GenericUsable

# Base class for all usable objects in the game.
# This is a port of the Unity GenericUsable script, simplified for single-player.
# Networking (Photon) has been removed; all methods are local.

# Returns the sprite to display for this usable (e.g., in the UI).
# Un-typed param (C# signature is `Kobold k`); subclasses may narrow it.
func get_sprite(kobold) -> Texture2D:
	return null

# Returns whether the given kobold can use this object.
# Un-typed param (C# signature is `Kobold k`); subclasses may narrow it.
func can_use(kobold) -> bool:
	return true

# Called locally when the player tries to use this object.
# In single-player, this directly triggers the use action.
# Un-typed param (C# signature is `Kobold k`); subclasses may narrow it.
func local_use(kobold) -> void:
	use()

# The main use action. Override in subclasses.
func use() -> void:
	pass

# Save/load methods for persistence. Override as needed.
func save(data: Dictionary) -> void:
	pass

func load(data: Dictionary) -> void:
	pass

func _ready() -> void:
	# No PhotonView setup needed in Godot.
	pass
