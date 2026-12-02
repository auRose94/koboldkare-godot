extends Resource

class_name DecalQualitySetting

@export var value: float = 0.5:
	set(new_value):
		value = new_value
	get:
		return value

func _init() -> void:
	# Default initialization if needed
	pass

func get_value() -> float:
	return value

func set_value(val: float) -> void:
	value = clamp(val, 0.0, 1.0)
	var graphics_memory_mb: float = _get_graphics_memory_size_mb()
	var min_budget: float = min(64.0, graphics_memory_mb * 0.025)
	var max_budget: float = min(2048.0, graphics_memory_mb * 0.20)

	# PaintDecal is a placeholder for the actual decal system
	PaintDecal.set_memory_budget_mb(remap(value, 0.0, 1.0, min_budget, max_budget))
	PaintDecal.set_texels_per_meter(remap(value, 0.0, 1.0, 32.0, 512.0))
	PaintDecal.set_dilation(value > 0.5)

func remap(x: float, in_min: float, in_max: float, out_min: float, out_max: float) -> float:
	return (x - in_min) / (in_max - in_min) * (out_max - out_min) + out_min

func _get_graphics_memory_size_mb() -> float:
	# Godot does not expose GPU memory directly; use a heuristic or default value
	var total_ram := DisplayServer.screen_get_size().x * DisplayServer.screen_get_size().y * 4.0 / (1024.0 * 1024.0)
	return max(512.0, total_ram)  # fallback to at least 512 MB

# Placeholder for the actual decal system
class PaintDecal:
	static func set_memory_budget_mb(_budget: float) -> void:
		pass
	static func set_texels_per_meter(_texels: float) -> void:
		pass
	static func set_dilation(_enabled: bool) -> void:
		pass