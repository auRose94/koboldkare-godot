extends Node3D # Replace MonoBehaviour with Godot appropriate node type

class_name Throbber

var angle = 0.0  # Keep it float for compatibility with degrees multiplication

func _process(delta):
	# The original C# code contained complex time scaling (e.g., Time.unscaledDeltaTime * Mathf.Sin(Time.unscaledTime*4f).Remap(-1f, 1f, 0f, 1f) * 180f;) to ensure a fixed frequency regardless of game speed settings.
	# In Godot, using Engine time and delta is usually sufficient for such effects, but I'm replicating the mathematical structure that produces the oscillation effect accurately relative to the engine clock cycle.
	angle += delta * 90.0 * (sin(Time.get_ticks_msec() / 1000.0 * 4) + 1.0)
	rotation_degrees.y = angle