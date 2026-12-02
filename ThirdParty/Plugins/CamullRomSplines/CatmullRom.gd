class_name CatmullRom
extends RefCounted
# Catmull-Rom spline utility class.
# Ported from Unity C# to Godot 4 GDScript.

# Returns a dictionary with keys: "position", "tangent", "normal".
static func evaluate(start: Vector3, tan_point1: Vector3, tan_point2: Vector3, end: Vector3, t: float) -> Dictionary:
	var position: Vector3 = calculate_position(start, tan_point1, tan_point2, end, t)
	var tangent: Vector3 = calculate_tangent(start, tan_point1, tan_point2, end, t)
	var normal: Vector3 = normal_from_tangent(tangent)
	return {"position": position, "tangent": tangent, "normal": normal}

static func calculate_position(start: Vector3, tan_point1: Vector3, tan_point2: Vector3, end: Vector3, t: float) -> Vector3:
	# Hermite curve formula:
	# (2t^3 - 3t^2 + 1) * p0 + (t^3 - 2t^2 + t) * m0 + (-2t^3 + 3t^2) * p1 + (t^3 - t^2) * m1
	var position: Vector3 = (2.0 * t * t * t - 3.0 * t * t + 1.0) * start \
		+ (t * t * t - 2.0 * t * t + t) * tan_point1 \
		+ (-2.0 * t * t * t + 3.0 * t * t) * end \
		+ (t * t * t - t * t) * tan_point2
	return position

static func calculate_tangent(start: Vector3, tan_point1: Vector3, tan_point2: Vector3, end: Vector3, t: float) -> Vector3:
	# p'(t) = (6t² - 6t)p0 + (3t² - 4t + 1)m0 + (-6t² + 6t)p1 + (3t² - 2t)m1
	var tangent: Vector3 = (6 * t * t - 6 * t) * start \
		+ (3 * t * t - 4 * t + 1) * tan_point1 \
		+ (-6 * t * t + 6 * t) * end \
		+ (3 * t * t - 2 * t) * tan_point2
	return tangent.normalized()

static func approximate_length(start: Vector3, tan_point1: Vector3, tan_point2: Vector3, end: Vector3, subdiv: int) -> float:
	var last_point: Vector3 = calculate_position(start, tan_point1, tan_point2, end, 0.0)
	var length: float = 0.0
	for i in range(1, subdiv):
		var t: float = float(i) / float(subdiv)
		var next_point: Vector3 = calculate_position(start, tan_point1, tan_point2, end, t)
		length += last_point.distance_to(next_point)
		last_point = next_point
	return length

static func normal_from_tangent(tangent: Vector3) -> Vector3:
	return tangent.cross(Vector3.UP).normalized() / 2.0

# Returns a dictionary with keys "point" and "t".
static func closest_point_on_curve(pt: Vector3, start: Vector3, tan_point1: Vector3, tan_point2: Vector3, end: Vector3, ndivs: int) -> Dictionary:
	var best_t: float = 0.0
	var best_point: Vector3 = Vector3.ZERO
	var best_distance: float = INF
	for i in range(ndivs + 1):
		var t: float = float(i) / float(ndivs)
		var p: Vector3 = calculate_position(start, tan_point1, tan_point2, end, t)
		var dist_sq: float = p.distance_squared_to(pt)
		if i == 0 or dist_sq < best_distance:
			best_distance = dist_sq
			best_t = t
			best_point = p
	return {"point": best_point, "t": best_t}