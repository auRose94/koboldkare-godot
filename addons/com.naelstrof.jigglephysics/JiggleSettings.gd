class_name JiggleSettings
extends Resource

@export_range(0.0, 2.0) var gravity_multiplier: float = 1.0
@export_range(0.0, 1.0) var friction: float = 0.4
@export_range(0.0, 1.0) var angle_elasticity: float = 0.4
@export_range(0.0, 1.0) var blend: float = 1.0
@export_range(0.0, 1.0) var air_drag: float = 0.1
@export_range(0.0, 1.0) var length_elasticity: float = 0.8
@export_range(0.0, 1.0) var elasticity_soften: float = 0.0
@export_range(0.0, 1.0) var radius_multiplier: float = 0.0
@export var radius_curve: Curve = Curve.new()

func _init() -> void:
	if radius_curve.point_count == 0:
		radius_curve.add_point(Vector2(0.0, 1.0))
		radius_curve.add_point(Vector2(1.0, 0.0))

func get_data() -> Dictionary:
	return {
		"gravity_multiplier": gravity_multiplier,
		"friction": friction,
		"air_drag": air_drag,
		"blend": blend,
		"angle_elasticity": angle_elasticity,
		"elasticity_soften": elasticity_soften,
		"length_elasticity": length_elasticity,
		"radius_multiplier": radius_multiplier,
	}

func set_data(data: Dictionary) -> void:
	gravity_multiplier = data.get("gravity_multiplier", gravity_multiplier)
	friction = data.get("friction", friction)
	angle_elasticity = data.get("angle_elasticity", angle_elasticity)
	blend = data.get("blend", blend)
	air_drag = data.get("air_drag", air_drag)
	length_elasticity = data.get("length_elasticity", length_elasticity)
	elasticity_soften = data.get("elasticity_soften", elasticity_soften)
	radius_multiplier = data.get("radius_multiplier", radius_multiplier)

func get_radius(normalized_index: float) -> float:
	return radius_multiplier * radius_curve.sample(normalized_index)

func set_radius_curve(curve: Curve) -> void:
	radius_curve = curve