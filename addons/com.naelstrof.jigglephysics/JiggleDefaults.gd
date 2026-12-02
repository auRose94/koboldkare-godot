## Project-wide defaults for the jiggle system (Unity Physics.gravity
## equivalent). Reads the Godot project physics settings, falling back to
## 9.81 down like the Unity default.

class_name JiggleDefaults
extends RefCounted

static func get_default_gravity() -> Vector3:
	var magnitude := 9.81
	var direction := Vector3.DOWN
	if ProjectSettings.has_setting("physics/3d/default_gravity"):
		var g: Variant = ProjectSettings.get_setting("physics/3d/default_gravity")
		if g is float or g is int:
			magnitude = float(g)
	if ProjectSettings.has_setting("physics/3d/default_gravity_vector"):
		var v: Variant = ProjectSettings.get_setting("physics/3d/default_gravity_vector")
		if v is Vector3:
			direction = v
	return direction * magnitude
