class_name Bezier
extends RefCounted

static var s_temp_points: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]

static func bezier_point(start_position: Vector3, start_tangent: Vector3, end_tangent: Vector3, end_position: Vector3, t: float) -> Vector3:
	var s = 1.0 - t
	return start_position * s * s * s + start_tangent * s * s * t * 3.0 + end_tangent * s * t * t * 3.0 + end_position * t * t * t

static func bezier_slope(start_position: Vector3, start_tangent: Vector3, end_tangent: Vector3, end_position: Vector3, t: float) -> Vector3:
	var s = 1.0 - t
	return s * s * 3 * (start_tangent - start_position) + 6 * s * t * (end_tangent - start_tangent) + 3 * t * t * (end_position - end_tangent)

static func closest_point_on_curve(point: Vector3, start_position: Vector3, end_position: Vector3, start_tangent: Vector3, end_tangent: Vector3) -> Dictionary:
	var start_to_end = end_position - start_position
	var start_to_tangent = start_tangent - start_position
	var end_to_tangent = end_tangent - end_position
	var sqr_error = 0.001

	if _colinear(start_to_tangent, start_to_end, sqr_error) and _colinear(end_to_tangent, start_to_end, sqr_error):
		var t: float
		var point_on_segment = _closest_point_to_segment(point, start_position, end_position, t)
		return {"point": point_on_segment, "t": t}

	var left_start_position: Vector3
	var left_end_position: Vector3
	var left_start_tangent: Vector3
	var left_end_tangent: Vector3
	var right_start_position: Vector3
	var right_end_position: Vector3
	var right_start_tangent: Vector3
	var right_end_tangent: Vector3

	var left_start_t = 0.0
	var left_end_t = 0.5
	var right_start_t = 0.5
	var right_end_t = 1.0

	var split = _split_bezier(0.5, start_position, end_position, start_tangent, end_tangent)
	left_start_position = split["left_start_position"]
	left_end_position = split["left_end_position"]
	left_start_tangent = split["left_start_tangent"]
	left_end_tangent = split["left_end_tangent"]
	right_start_position = split["right_start_position"]
	right_end_position = split["right_end_position"]
	right_start_tangent = split["right_start_tangent"]
	right_end_tangent = split["right_end_tangent"]

	var left_result = _closest_point_on_curve_iterative(point, left_start_position, left_end_position, left_start_tangent, left_end_tangent, sqr_error, left_start_t, left_end_t)
	var right_result = _closest_point_on_curve_iterative(point, right_start_position, right_end_position, right_start_tangent, right_end_tangent, sqr_error, right_start_t, right_end_t)

	var point_left = left_result["point"]
	var point_right = right_result["point"]
	var t_left = left_result["start_t"]
	var t_right = right_result["start_t"]

	if (point - point_left).length_squared() < (point - point_right).length_squared():
		return {"point": point_left, "t": t_left}
	else:
		return {"point": point_right, "t": t_right}

static func closest_point_on_curve_fast(point: Vector3, start_position: Vector3, end_position: Vector3, start_tangent: Vector3, end_tangent: Vector3) -> Dictionary:
	var sqr_error = 0.001
	var start_t = 0.0
	var end_t = 1.0
	var result = _closest_point_on_curve_iterative(point, start_position, end_position, start_tangent, end_tangent, sqr_error, start_t, end_t)
	return {"point": result["point"], "t": result["start_t"]}

static func _closest_point_on_curve_iterative(point: Vector3, start_position: Vector3, end_position: Vector3, start_tangent: Vector3, end_tangent: Vector3, sqr_error: float, start_t: float, end_t: float) -> Dictionary:
	while (start_position - end_position).length_squared() > sqr_error:
		var start_to_end = end_position - start_position
		var start_to_tangent = start_tangent - start_position
		var end_to_tangent = end_tangent - end_position

		if _colinear(start_to_tangent, start_to_end, sqr_error) and _colinear(end_to_tangent, start_to_end, sqr_error):
			var t: float
			var closest_point = _closest_point_to_segment(point, start_position, end_position, t)
			t *= (end_t - start_t)
			start_t += t
			end_t -= t
			return {"point": closest_point, "start_t": start_t, "end_t": end_t}

		var split = _split_bezier(0.5, start_position, end_position, start_tangent, end_tangent)
		var left_start_position = split["left_start_position"]
		var left_end_position = split["left_end_position"]
		var left_start_tangent = split["left_start_tangent"]
		var left_end_tangent = split["left_end_tangent"]
		var right_start_position = split["right_start_position"]
		var right_end_position = split["right_end_position"]
		var right_start_tangent = split["right_start_tangent"]
		var right_end_tangent = split["right_end_tangent"]

		s_temp_points[0] = left_start_position
		s_temp_points[1] = left_start_tangent
		s_temp_points[2] = left_end_tangent

		var sqr_distance_left = _sqr_distance_to_poly_line(point, s_temp_points)

		s_temp_points[0] = right_end_position
		s_temp_points[1] = right_end_tangent
		s_temp_points[2] = right_start_tangent

		var sqr_distance_right = _sqr_distance_to_poly_line(point, s_temp_points)

		if sqr_distance_left < sqr_distance_right:
			start_position = left_start_position
			end_position = left_end_position
			start_tangent = left_start_tangent
			end_tangent = left_end_tangent
			end_t -= (end_t - start_t) * 0.5
		else:
			start_position = right_start_position
			end_position = right_end_position
			start_tangent = right_start_tangent
			end_tangent = right_end_tangent
			start_t += (end_t - start_t) * 0.5

	return {"point": end_position, "start_t": start_t, "end_t": end_t}

static func _split_bezier(t: float, start_position: Vector3, end_position: Vector3, start_right_tangent: Vector3, end_left_tangent: Vector3) -> Dictionary:
	var tangent0 = start_right_tangent - start_position
	var tangent1 = end_left_tangent - end_position
	var tangent_edge = end_left_tangent - start_right_tangent

	var tangent_point0 = start_position + tangent0 * t
	var tangent_point1 = end_position + tangent1 * (1.0 - t)
	var tangent_edge_point = start_right_tangent + tangent_edge * t

	var new_tangent0 = tangent_point0 + (tangent_edge_point - tangent_point0) * t
	var new_tangent1 = tangent_point1 + (tangent_edge_point - tangent_point1) * (1.0 - t)
	var new_tangent_edge = new_tangent1 - new_tangent0

	var bezier_point = new_tangent0 + new_tangent_edge * t

	return {
		"left_start_position": start_position,
		"left_end_position": bezier_point,
		"left_start_tangent": tangent_point0,
		"left_end_tangent": new_tangent0,
		"right_start_position": bezier_point,
		"right_end_position": end_position,
		"right_start_tangent": new_tangent1,
		"right_end_tangent": tangent_point1
	}

static func bezier_approx_length(start_position: Vector3, end_position: Vector3, start_right_tangent: Vector3, end_left_tangent: Vector3) -> float:
	var chord = end_position.distance_to(start_position)
	var cont_net = start_position.distance_to(start_right_tangent) + start_right_tangent.distance_to(end_left_tangent) + end_left_tangent.distance_to(end_position)
	return (cont_net + chord) / 2.0

static func _closest_point_to_segment(point: Vector3, segment_start: Vector3, segment_end: Vector3, t: float) -> Vector3:
	var relative_point = point - segment_start
	var segment = segment_end - segment_start
	var segment_direction = segment.normalized()
	var length = segment.length()

	var dot = relative_point.dot(segment_direction)

	if dot <= 0.0:
		dot = 0.0
	elif dot >= length:
		dot = length

	t = dot / length
	return segment_start + segment * t

static func _sqr_distance_to_poly_line(point: Vector3, points: Array[Vector3]) -> float:
	var min_distance = INF

	for i in range(points.size() - 1):
		var distance = _sqr_distance_to_segment(point, points[i], points[i + 1])
		if distance < min_distance:
			min_distance = distance

	return min_distance

static func _sqr_distance_to_segment(point: Vector3, segment_start: Vector3, segment_end: Vector3) -> float:
	var relative_point = point - segment_start
	var segment = segment_end - segment_start
	var segment_direction = segment.normalized()
	var length = segment.length()

	var dot = relative_point.dot(segment_direction)

	if dot <= 0.0:
		return (point - segment_start).length_squared()
	elif dot >= length:
		return (point - segment_end).length_squared()

	return relative_point.cross(segment_direction).length_squared()

static func _colinear(v1: Vector3, v2: Vector3, error: float = 0.0001) -> bool:
	return abs(v1.x * v2.y - v1.y * v2.x + v1.x * v2.z - v1.z * v2.x + v1.y * v2.z - v1.z * v2.y) < error