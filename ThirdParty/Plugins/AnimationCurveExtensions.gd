class_name AnimationCurveExtensions
## Static helper functions for Curve (Godot 4).
## Ported from Unity's AnimationCurveExtensions.

const DELTA = 0.000001

## Find first derivative of curve at point x (uses curve's domain)
static func differentiate(curve: Curve, x: float) -> float:
	var x_min = curve.get_point_position(0).x
	var x_max = curve.get_point_position(curve.point_count - 1).x
	return differentiate_range(curve, x, x_min, x_max)

## Find first derivative of curve at point x within given range
static func differentiate_range(curve: Curve, x: float, x_min: float, x_max: float) -> float:
	var x1 = max(x_min, x - DELTA)
	var x2 = min(x_max, x + DELTA)
	var y1 = curve.sample(x1)
	var y2 = curve.sample(x2)
	return (y2 - y1) / (x2 - x1)

## Generate a derivative curve by sampling slopes
## smoothing parameter is accepted but not implemented (simplification omitted)
static func derivative(curve: Curve, resolution: int = 100, smoothing: float = 0.05) -> Curve:
	var slopes: Array[float] = []
	for i in range(resolution):
		slopes.append(differentiate(curve, float(i) / resolution))
	
	var points: Array[Vector2] = []
	for i in range(slopes.size()):
		points.append(Vector2(float(i) / resolution, slopes[i]))
	
	# NOTE: Unity's LineUtility.Simplify is not implemented.
	# If smoothing > 0, you could implement a simplification algorithm here.
	
	var derivative_curve = Curve.new()
	for p in points:
		derivative_curve.add_point(p)
	return derivative_curve

## Find integral of curve between x_start and x_end using trapezoidal rule
static func integrate(curve: Curve, x_start: float = 0.0, x_end: float = 1.0, slice_count: int = 100) -> float:
	var slice_width = (x_end - x_start) / slice_count
	var total = (curve.sample(x_start) + curve.sample(x_end)) / 2.0
	for i in range(1, slice_count):
		total += curve.sample(x_start + i * slice_width)
	return slice_width * total