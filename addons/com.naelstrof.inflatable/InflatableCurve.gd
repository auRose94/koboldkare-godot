extends Resource
class_name InflatableCurve

@export var bounce_curve: Curve
@export var bounce_duration: float

func get_bounce_duration() -> float:
	return bounce_duration

func evaluate_curve(t: float) -> float:
	if bounce_curve:
		return bounce_curve.sample(t)
	return 0.0