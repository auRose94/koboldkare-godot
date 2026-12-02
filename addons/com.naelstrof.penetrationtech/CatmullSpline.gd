class_name CatmullSpline
extends RefCounted

## Faithful GDScript port of KoboldKare/Packages/com.naelstrof.penetrationtech/
## Scripts/CatmullSpline.cs (centripetal Catmull-Rom, Naelstrof). Replaces the
## polyline stub.
##
## WEIGHT MATRICES
##   Unity stores each baked segment as a Matrix4x4 whose ROWS are the
##   Catmull-Rom basis factors; GetPosition(weightBlock, t) is
##   weightBlock * Vector4(1, t, t*t, t*t*t), i.e. each row dotted with the
##   basis vector. Each segment here is a PackedVector4Array of 4 rows
##   (row-major) sampled with the same row-dot. Unity's point matrix
##   Matrix4x4(p0, p1, p2, p3) is built from Vector3 columns, and Unity's
##   implicit Vector3 -> Vector4 conversion sets w = 0, so the product's 4th
##   row is zero -- kept identical (it is packed to the shader and ignored).
##
## SHADER PACKING (KodotKare/KoboldKare/Shaders/penetration_deform.gdshaderinc)
##   pack_for_shader() / pack_curves_for_shader() emit flattened arrays keyed
##   to the shaderinc uniform names (curve slot c, segment s, matrix row r):
##     _CatmullSplinesPointCount[c]     = segment count + 1 (Unity weights.Count + 1)
##     _CatmullSplinesArcLength[c]      = arc_length
##     _CatmullSplinesWeights[128]      = one vec4 per matrix row at
##                                        c*SUB_SPLINE_COUNT*4 + s*4 + r
##                                        (s capped at 8, exactly like
##                                        CatmullDeformer.CatmullSplineData;
##                                        Unity weights[s*16 + r*4 + k] -> component k)
##     _CatmullSplinesDistanceLUT[128]  = c*DISTANCE_COUNT + i, i in 0..31
##     _CatmullSplinesBinormalLUT[64]   = c*BINORMAL_COUNT + i, i in 0..15
##   Unused curve slots stay zeroed, matching Unity's NativeArray-backed
##   ComputeBuffer (the shader skips a slot when its PenetratorData blend is 0).
##
## FAITHFUL QUIRKS KEPT FROM UNITY
##   - arc_length is the distance LUT's last sample (t = 31/32): the baker
##     never samples t = 1, so arcLength misses the final 1/32 of the curve.
##   - get_distance_from_time()'s bucket remap divides by count (32) but
##     multiplies by count - 1 (31), so it drifts a percent or two and
##     overshoots the last LUT entry for t near 1 (identical math to the
##     shaderinc's TimeToDistance).
##   - get_closest_time_from_position(_fast) sample grids are i/samples for
##     i in 0..samples-1, so they never probe t = 1.
##
## PORT DEVIATIONS (guards where Unity throws or reads garbage)
##   - Empty / single-point paths: Unity indexes weights[-1] / LUT[-2] and
##     throws; the port returns zero samples / 0.0 instead of crashing.
##   - get_binormal_from_t() clamps the LUT lerp to [0, 1]: Unity C# leaves
##     lerpT unclamped (it extrapolates past binormalLUT[index + 1], up to
##     lerpT = 1.875 at t = 1.0), and the flattened shader-side variant
##     (penetration_deform.gdshaderinc GetBinormalFromT) reads index + 1 with
##     no clamp at all, touching the next curve's LUT block at t == 1.0. The
##     port clamps, so t == 1.0 returns the last baked binormal exactly. The
##     shaderinc's advice ("keep holeT < 1.0") still applies on the runtime
##     side; this guard only makes the endpoint well-defined on the CPU.
##   - Godot floats are 64-bit (Unity 32-bit); the packed uniforms are float32
##     so baked data still agrees with the shader to float32 precision.
##
## Unity's dead code (the unused `catmullMatrix` static and the private
## `Lerp`/`SetWeights` helpers) is omitted; the general (non-Fast)
## GenerateCentripetalCatmullMatrix is transcribed too but, exactly like
## upstream, nothing calls it.

# Same constant names/values as penetration_deform.gdshaderinc and Unity's
# CatmullSplineData struct.
const SUB_SPLINE_COUNT := 8
const BINORMAL_COUNT := 16
const DISTANCE_COUNT := 32
const CURVE_COUNT := 4

# LUT resolutions baked by set_weights_from_points; Unity hardcodes
# GenerateDistanceLUT(32) / GenerateBinormalLUT(16) in SetWeightsFromPoints.
const DISTANCE_LUT_RESOLUTION := DISTANCE_COUNT
const BINORMAL_LUT_RESOLUTION := BINORMAL_COUNT

# Control points the spline was last baked from. Kept as a public property for
# stub compatibility (FluidStream.gd assigns spline.points directly); the
# setter rebakes weights/LUTs.
var _points: Array[Vector3] = []
var points: Array[Vector3] = []:
	get:
		return _points
	set(value):
		_points.assign(value)
		set_weights_from_points(_points)

# One PackedVector4Array per segment: 4 matrix rows, row-major.
var weights: Array[PackedVector4Array] = []
var _distance_lut := PackedFloat32Array()
var _binormal_lut := PackedVector3Array()
var bounds: Array[AABB] = []
var arc_length := 0.0


# -- Baking -------------------------------------------------------------------

## Unity: CatmullSpline.SetWeightsFromPoints. Accepts an Array[Vector3] or a
## PackedVector3Array (Penetrable.gd passes the latter). Returns self (fluent,
## like Unity).
func set_weights_from_points(new_points) -> CatmullSpline:
	_points.assign(new_points)
	weights.clear()
	get_weights_from_points(weights, _points)
	generate_distance_lut(DISTANCE_LUT_RESOLUTION)
	generate_binormal_lut(BINORMAL_LUT_RESOLUTION)
	bounds.clear()
	return self


## Unity: static CatmullSpline.GetWeightsFromPoints(weightCollection, newPoints).
## Centripetal Catmull-Rom (alpha = 0.5), projected phantom points on both
## ends; appends one 4x4 row-major basis matrix per segment.
static func get_weights_from_points(weight_collection: Array[PackedVector4Array], new_points: PackedVector3Array) -> void:
	# 0 for standard Catmull-Rom
	# 0.5 for Centripetal Catmull-Rom
	# 1 for Chordal Catmull-Rom
	const ALPHA := 0.5
	for i in range(new_points.size() - 1):
		var distance := 0.0
		var interval1: float
		var p0: Vector3
		var p1 := new_points[i]
		var p2 := new_points[i + 1]
		var p3: Vector3
		if i == 0: # Projected point
			var previous_point := p1 + (p1 - p2)
			p0 = previous_point
			distance += _get_knot_interval(previous_point, p1, ALPHA)
			interval1 = distance
		else:
			var previous_point := new_points[i - 1]
			p0 = previous_point
			distance += _get_knot_interval(previous_point, p1, ALPHA)
			interval1 = distance
		distance += _get_knot_interval(p1, p2, ALPHA)
		var interval2 := distance
		if i >= new_points.size() - 2: # Projected end
			var point_after := p2 + (p2 - p1)
			p3 = point_after
			distance += _get_knot_interval(p2, point_after, ALPHA)
		else:
			var point_after := new_points[i + 2]
			p3 = point_after
			distance += _get_knot_interval(p2, point_after, ALPHA)
		# Unity: new Matrix4x4(p0, p1, p2, p3) * GenerateCentripetalCatmullMatrixFast(...).
		# The point matrix's columns are p0..p3; its rows are the component
		# gather below, and its 4th row is zero because Unity's implicit
		# Vector3 -> Vector4 conversion sets w = 0.
		var point_matrix := PackedVector4Array([
			Vector4(p0.x, p1.x, p2.x, p3.x),
			Vector4(p0.y, p1.y, p2.y, p3.y),
			Vector4(p0.z, p1.z, p2.z, p3.z),
			Vector4(0.0, 0.0, 0.0, 0.0),
		])
		weight_collection.append(_mat4_rows_mul(point_matrix, _generate_centripetal_catmull_matrix_fast(
			_remap(0.0, interval1 / distance, interval2 / distance, 0.0, 1.0),
			_remap(1.0, interval1 / distance, interval2 / distance, 0.0, 1.0))))


## Unity: GenerateDistanceLUT. resolution samples at t = i/resolution, i in
## 0..resolution-1; note t = 1 is never sampled (Unity quirk kept), so
## arc_length ends up being the distance at t = 31/32.
func generate_distance_lut(resolution: int) -> void:
	var dist := 0.0
	var last_position := get_position_from_t(0.0)
	_distance_lut.clear()
	for i in resolution:
		var t := float(i) / float(resolution)
		var position := get_position_from_t(t)
		dist += last_position.distance_to(position)
		last_position = position
		_distance_lut.append(dist)
	arc_length = dist


## Unity: GenerateBinormalLUT. Parallel-transport frames (Frenet-style flip
## avoidance); initial frame from Vector3.up with a Vector3.right fallback.
func generate_binormal_lut(resolution: int) -> void:
	# https://en.wikipedia.org/wiki/Frenet%E2%80%93Serret_formulas
	# https://janakiev.com/blog/framing-parametric-curves/
	_binormal_lut.clear()
	var last_tangent := get_velocity_from_t(0.0).normalized()
	# Initial reference frame, uses Vector3.up
	var last_binormal := get_velocity_from_t(0.0).cross(Vector3.UP).normalized()
	if last_binormal.length() == 0.0:
		last_binormal = get_velocity_from_t(0.0).cross(Vector3.RIGHT).normalized()
	for i in resolution:
		var t := float(i) / float(resolution)
		# (Unity also samples GetPositionFromT(t) here but never uses it.)
		var tangent := get_velocity_from_t(t).normalized()
		var binormal := last_tangent.cross(tangent)
		if binormal.length() == 0.0:
			binormal = last_binormal
		else:
			# Unity's Vector3.Angle is degrees / Quaternion.AngleAxis degrees;
			# Godot's angle_to and Quaternion(axis, angle) are radians.
			var theta := last_tangent.angle_to(tangent)
			binormal = Quaternion(binormal.normalized(), theta) * last_binormal
		last_tangent = tangent
		last_binormal = binormal
		_binormal_lut.append(binormal)


## Unity: GenerateBounds. Analytic per-axis extremes: the derivative written in
## terms of t, solved with the quadratic formula (Freya Holmer's strategy).
func generate_bounds() -> void:
	bounds.clear()
	for weight_group in weights:
		var a := _weights_dot(weight_group, Vector4(0.0, 0.0, 0.0, 3.0))
		var b := _weights_dot(weight_group, Vector4(0.0, 0.0, 2.0, 0.0))
		var c := _weights_dot(weight_group, Vector4(0.0, 1.0, 0.0, 0.0))

		# Good ol' quadratic formula. We solve it for each axis (X, Y, Z).
		var tp_x := (-b.x + sqrt(b.x * b.x - 4.0 * a.x * c.x)) / (2.0 * a.x)
		var tp_y := (-b.y + sqrt(b.y * b.y - 4.0 * a.y * c.y)) / (2.0 * a.y)
		var tp_z := (-b.z + sqrt(b.z * b.z - 4.0 * a.z * c.z)) / (2.0 * a.z)

		var tn_x := (-b.x - sqrt(b.x * b.x - 4.0 * a.x * c.x)) / (2.0 * a.x)
		var tn_y := (-b.y - sqrt(b.y * b.y - 4.0 * a.y * c.y)) / (2.0 * a.y)
		var tn_z := (-b.z - sqrt(b.z * b.z - 4.0 * a.z * c.z)) / (2.0 * a.z)

		var bound := AABB(get_position(weight_group, 0.0), Vector3.ZERO)
		# If the floats are out of our range, or if they're NaN (from a
		# negative sqrt), we discard them.
		if _check_minima_maxima(tp_x):
			bound = bound.expand(get_position(weight_group, tp_x))
		if _check_minima_maxima(tn_x):
			bound = bound.expand(get_position(weight_group, tn_x))
		if _check_minima_maxima(tp_y):
			bound = bound.expand(get_position(weight_group, tp_y))
		if _check_minima_maxima(tn_y):
			bound = bound.expand(get_position(weight_group, tn_y))
		if _check_minima_maxima(tp_z):
			bound = bound.expand(get_position(weight_group, tp_z))
		if _check_minima_maxima(tn_z):
			bound = bound.expand(get_position(weight_group, tn_z))
		bound = bound.expand(get_position(weight_group, 1.0))
		bounds.append(bound)


# -- Basis matrix math (Unity statics) ----------------------------------------

## Unity: static CatmullSpline.GetPosition -- weightBlock * (1, t, t^2, t^3).
static func get_position(weight_block: PackedVector4Array, t: float) -> Vector3:
	return _weights_dot(weight_block, Vector4(1.0, t, t * t, t * t * t))


## Unity: static CatmullSpline.GetVelocity -- weightBlock * (0, 1, 2t, 3t^2).
## Not normalized; use get_tangent_from_t for the unit tangent.
static func get_velocity(weight_block: PackedVector4Array, t: float) -> Vector3:
	return _weights_dot(weight_block, Vector4(0.0, 1.0, 2.0 * t, 3.0 * t * t))


## Unity: static CatmullSpline.GetAcceleration -- weightBlock * (0, 0, 2, 6t).
static func get_acceleration(weight_block: PackedVector4Array, t: float) -> Vector3:
	return _weights_dot(weight_block, Vector4(0.0, 0.0, 2.0, 6.0 * t))


static func _weights_dot(w: PackedVector4Array, v: Vector4) -> Vector3:
	# Unity Matrix4x4 * Vector4: each matrix row dotted with the vector.
	return Vector3(
		w[0].x * v.x + w[0].y * v.y + w[0].z * v.z + w[0].w * v.w,
		w[1].x * v.x + w[1].y * v.y + w[1].z * v.z + w[1].w * v.w,
		w[2].x * v.x + w[2].y * v.y + w[2].z * v.z + w[2].w * v.w)


## Unity Matrix4x4 operator*, both operands stored row-major as 4 Vector4 rows.
static func _mat4_rows_mul(a: PackedVector4Array, b: PackedVector4Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	out.resize(4)
	for i in 4:
		out[i] = a[i].x * b[0] + a[i].y * b[1] + a[i].z * b[2] + a[i].w * b[3]
	return out


static func _remap(value: float, from1: float, to1: float, from2: float, to2: float) -> float:
	return (value - from1) / (to1 - from1) * (to2 - from2) + from2


static func _get_knot_interval(a: Vector3, b: Vector3, alpha: float) -> float:
	return pow((a - b).length_squared(), 0.5 * alpha)


## Unity: GenerateCentripetalCatmullMatrix (general knot version). Nothing
## calls it upstream -- the baker uses the Fast variant with b = 0, c = 1 --
## it is transcribed here for parity/reference only.
static func _generate_centripetal_catmull_matrix(a: float, b: float, c: float, d: float) -> PackedVector4Array:
	var p0_fact := Vector4(b * c * c, -2.0 * b * c - c * c, b + 2.0 * c, -1.0) * (1.0 / ((b - a) * (c - a) * (c - b)))
	var p1_fact := Vector4(-a * c * c, 2.0 * a * c + c * c, -a - 2.0 * c, 1.0) * (1.0 / ((b - a) * (c - a) * (c - b)))
	p1_fact += Vector4(-a * c * c, 2.0 * a * c + c * c, -a - 2.0 * c, 1.0) * (1.0 / ((c - b) * (c - a) * (c - b)))
	p1_fact += Vector4(-b * c * d, b * d + b * c + c * d, -d - c - b, 1.0) * (1.0 / ((c - b) * (d - b) * (c - b)))
	var p2_fact := Vector4(a * b * c, -a * b - a * c - b * c, a + b + c, -1.0) * (1.0 / ((c - b) * (c - a) * (c - b)))
	p2_fact += Vector4(d * b * b, -(b * b) - 2.0 * b * d, d + 2.0 * b, -1.0) * (1.0 / ((c - b) * (d - b) * (c - b)))
	p2_fact += Vector4(d * b * b, -(b * b) - 2.0 * b * d, d + 2.0 * b, -1.0) * (1.0 / ((d - c) * (d - b) * (c - b)))
	var p3_fact := Vector4(-c * b * b, b * b + 2.0 * b * c, -c - 2.0 * b, 1.0) * (1.0 / ((d - c) * (d - b) * (c - b)))
	return PackedVector4Array([p0_fact, p1_fact, p2_fact, p3_fact])


## Unity: GenerateCentripetalCatmullMatrixFast -- the general matrix with the
## knots normalized to b = 0, c = 1. Returns 4 matrix rows (row-major).
static func _generate_centripetal_catmull_matrix_fast(a: float, d: float) -> PackedVector4Array:
	var p0_fact := Vector4(0.0, -1.0, 2.0, -1.0) * (1.0 / (-a * (1.0 - a)))
	var p1_fact := Vector4(-a, 2.0 * a + 1.0, -a - 2.0, 1.0) * (1.0 / (-a * (1.0 - a)))
	p1_fact += Vector4(-a, 2.0 * a + 1.0, -a - 2.0, 1.0) * (1.0 / (1.0 - a))
	p1_fact += Vector4(0.0, d, -d - 1.0, 1.0) * (1.0 / d)
	var p2_fact := Vector4(0.0, -a, a + 1.0, -1.0) * (1.0 / (1.0 - a))
	p2_fact += Vector4(0.0, 0.0, d, -1.0) * (1.0 / d)
	p2_fact += Vector4(0.0, 0.0, d, -1.0) * (1.0 / ((d - 1.0) * d))
	var p3_fact := Vector4(0.0, 0.0, -1.0, 1.0) * (1.0 / ((d - 1.0) * d))
	return PackedVector4Array([p0_fact, p1_fact, p2_fact, p3_fact])


static func _check_minima_maxima(t_value: float) -> bool:
	if is_nan(t_value) or clampf(t_value, 0.0, 1.0) != t_value:
		return false
	return true


# -- Accessors (Unity getters) ------------------------------------------------

func get_weights() -> Array[PackedVector4Array]:
	return weights


func get_distance_lut() -> PackedFloat32Array:
	return _distance_lut


func get_binormal_lut() -> PackedVector3Array:
	return _binormal_lut


func get_arc_length() -> float:
	return arc_length


## Stub-compat alias for get_arc_length() (DickDescriptor.gd calls this).
func get_total_length() -> float:
	return arc_length


func get_bounds() -> Array[AABB]:
	if bounds.size() != weights.size():
		generate_bounds()
	return bounds


# -- Sampling -----------------------------------------------------------------

## Unity: GetCurveSegmentTimeFromCurveTime(out int curveSegmentIndex, float t).
## Returns [curve_segment_index, sub_t].
func _get_curve_segment_time_from_curve_time(t: float) -> Array:
	if weights.is_empty():
		# Unity would Clamp(..., 0, -1) and index weights[-1] (throws).
		return [0, 0.0]
	var curve_segment_index := clampi(floori(t * float(weights.size())), 0, weights.size() - 1)
	var offseted := t - float(curve_segment_index) / float(weights.size())
	return [curve_segment_index, offseted * float(weights.size())]


func get_position_from_t(t: float) -> Vector3:
	if weights.is_empty():
		return Vector3.ZERO
	var segment := _get_curve_segment_time_from_curve_time(t)
	return get_position(weights[segment[0]], segment[1])


func get_tangent_from_t(t: float) -> Vector3:
	return get_velocity_from_t(t).normalized()


func get_velocity_from_t(t: float) -> Vector3:
	if weights.is_empty():
		return Vector3.ZERO
	var segment := _get_curve_segment_time_from_curve_time(t)
	return get_velocity(weights[segment[0]], segment[1])


func get_acceleration_from_t(t: float) -> Vector3:
	if weights.is_empty():
		return Vector3.ZERO
	var segment := _get_curve_segment_time_from_curve_time(t)
	return get_acceleration(weights[segment[0]], segment[1])


func get_binormal_from_t(t: float) -> Vector3:
	if _binormal_lut.is_empty():
		return Vector3.ZERO
	var index := clampi(floori(t * float(_binormal_lut.size() - 1)), 0, _binormal_lut.size() - 2)
	var offseted := t - float(index) / float(_binormal_lut.size())
	# GUARD (documented deviation from Unity): Unity C# leaves lerpT unclamped,
	# which extrapolates past binormalLUT[index + 1] in the top slice of the
	# bucket (lerpT = 1.875 at t = 1.0); the flattened shader-side variant in
	# penetration_deform.gdshaderinc reads index + 1 with NO clamp, so at
	# t == 1.0 it reads into the next curve's LUT block (the known upstream
	# holeT = 1.0 bug). The port clamps lerpT to [0, 1] and index + 1 to the
	# curve's own block, so t == 1.0 returns the last baked binormal exactly.
	var lerp_t := clampf(offseted * float(_binormal_lut.size() - 1), 0.0, 1.0)
	return _binormal_lut[index].lerp(_binormal_lut[index + 1], lerp_t)


## Unity: GetReferenceFrameFromT. Change-of-basis frame: rows
## (binormal, normal, tangent) inverted -- the inverse of that orthonormal
## matrix is its transpose, whose columns are (binormal, normal, tangent);
## Godot's Basis() constructor takes columns, so this builds the same matrix.
## Unity's matrix carries no translation, so the origin stays zero.
func get_reference_frame_from_t(t: float) -> Transform3D:
	var tangent := get_velocity_from_t(t).normalized()
	var binormal := get_binormal_from_t(t).normalized()
	var normal := tangent.cross(binormal)
	return Transform3D(Basis(binormal, normal, tangent), Vector3.ZERO)


func get_time_from_distance(distance: float) -> float:
	if distance > 0.0 and distance < arc_length:
		for i in range(_distance_lut.size() - 1):
			if distance > _distance_lut[i] and distance < _distance_lut[i + 1]:
				return _remap(distance, _distance_lut[i], _distance_lut[i + 1], float(i) / float(_distance_lut.size()), float(i + 1) / float(_distance_lut.size()))
	return distance / arc_length


func get_distance_from_time(t: float) -> float:
	if _distance_lut.is_empty():
		# Unity would index distanceLUT[-2] on an unbaked spline (throws).
		return 0.0
	t = clampf(t, 0.0, 1.0)
	var index := clampi(floori(t * float(_distance_lut.size() - 1)), 0, _distance_lut.size() - 2)
	var offseted := t - float(index) / float(_distance_lut.size())
	# NOTE: kept faithful -- the count vs count-1 remap makes this overshoot
	# the last LUT entry slightly for t near 1 (Unity C# and the shaderinc's
	# TimeToDistance both do exactly this).
	var lerp_t := offseted * float(_distance_lut.size() - 1)
	return lerpf(_distance_lut[index], _distance_lut[index + 1], lerp_t)


func get_position_from_distance(distance: float) -> Vector3:
	return get_position_from_t(get_time_from_distance(distance))


func get_velocity_from_distance(distance: float) -> Vector3:
	return get_velocity_from_t(get_time_from_distance(distance))


func get_acceleration_from_distance(distance: float) -> Vector3:
	return get_acceleration_from_t(get_time_from_distance(distance))


## Unity: GetDistanceFromSubT(start, end, subT) -- arc distance across a
## sub-section of the curve, used by hole sub-curve logic.
func get_distance_from_subt(start: int, end: int, sub_t: float) -> float:
	if weights.is_empty():
		# Unity would divide by zero and return NaN.
		return 0.0
	var sub_spline_count := weights.size()
	var sub_section := end - start
	var multi := float(sub_section) / float(sub_spline_count)
	var start_t := float(start) / float(sub_spline_count)
	var t := sub_t * multi + start_t
	return get_distance_from_time(t)


## Unity: GetClosestTimeFromPosition. Samples the whole curve at i/samples
## (never probes t = 1, kept faithful).
func get_closest_time_from_position(position: Vector3, samples: int = 32) -> float:
	var closest_t_value := 0.0
	var dist_to_curve := INF
	for i in samples:
		var t_sample := float(i) / float(samples)
		var sample_position := get_position_from_t(t_sample)
		var dist := sample_position.distance_to(position)
		if dist < dist_to_curve:
			closest_t_value = t_sample
			dist_to_curve = dist
	return closest_t_value


## Unity: GetClosestTimeFromPositionFast. Broad pass over per-segment bounds,
## then deliberate sampling inside just the closest segment.
func get_closest_time_from_position_fast(position: Vector3, samples: int = 32) -> float:
	if weights.is_empty():
		return 0.0
	# Broad pass that just finds the closest bounds
	var closest_bounds := 0
	var dist_to_bounds := INF
	var curve_bounds := get_bounds()
	for i in curve_bounds.size():
		# Unity Bounds.ClosestPoint: componentwise clamp of the point to the box.
		var closest_point := position.clamp(curve_bounds[i].position, curve_bounds[i].end)
		var dist := closest_point.distance_to(position)
		if dist < dist_to_bounds:
			closest_bounds = i
			dist_to_bounds = dist
	# With the closest sub-curve found, we can then do some very deliberate samples.
	var closest_t_value := 0.0
	var dist_to_curve := INF
	for i in samples:
		var t_sample := float(i) / float(samples)
		var sample_position := get_position(weights[closest_bounds], t_sample)
		var dist := sample_position.distance_to(position)
		if dist < dist_to_curve:
			closest_t_value = t_sample
			dist_to_curve = dist
	# Just gotta take it from subT to overall t value
	return closest_t_value / float(curve_bounds.size()) + float(closest_bounds) / float(curve_bounds.size())


# -- Shader packing -----------------------------------------------------------

## Packs this spline into one curve slot of the flattened
## penetration_deform.gdshaderinc uniform arrays. Returns a Dictionary keyed by
## the shaderinc uniform names, with every array sized to the full uniform
## (zero-filled outside the slot), so a feeder can assign the values straight
## to the material:
##   _CatmullSplinesPointCount   PackedInt32Array(4)
##   _CatmullSplinesArcLength    PackedFloat32Array(4)
##   _CatmullSplinesWeights      PackedVector4Array(128)  index c*32 + s*4 + r
##   _CatmullSplinesDistanceLUT  PackedFloat32Array(128)  index c*32 + i
##   _CatmullSplinesBinormalLUT  PackedVector3Array(64)   index c*16 + i
## Mirrors CatmullDeformer.CatmullSplineData's constructor (pointCount =
## weights.Count + 1; at most SUB_SPLINE_COUNT segments baked, the rest zero).
func pack_for_shader(curve_index: int = 0) -> Dictionary:
	var out := _zero_packed_shader_arrays()
	_pack_curve(out, self, clampi(curve_index, 0, CURVE_COUNT - 1))
	return out


## Packs up to CURVE_COUNT splines into the 4 curve slots (slot i = splines[i]).
static func pack_curves_for_shader(splines: Array) -> Dictionary:
	var out := _zero_packed_shader_arrays()
	for i in mini(splines.size(), CURVE_COUNT):
		var spline: CatmullSpline = splines[i]
		if spline == null:
			continue
		_pack_curve(out, spline, i)
	return out


static func _zero_packed_shader_arrays() -> Dictionary:
	var counts := PackedInt32Array()
	counts.resize(CURVE_COUNT)
	var arcs := PackedFloat32Array()
	arcs.resize(CURVE_COUNT)
	var weights_zeroed := PackedVector4Array()
	weights_zeroed.resize(SUB_SPLINE_COUNT * 4 * CURVE_COUNT)
	var distance_zeroed := PackedFloat32Array()
	distance_zeroed.resize(DISTANCE_COUNT * CURVE_COUNT)
	var binormal_zeroed := PackedVector3Array()
	binormal_zeroed.resize(BINORMAL_COUNT * CURVE_COUNT)
	return {
		"_CatmullSplinesPointCount": counts,
		"_CatmullSplinesArcLength": arcs,
		"_CatmullSplinesWeights": weights_zeroed,
		"_CatmullSplinesDistanceLUT": distance_zeroed,
		"_CatmullSplinesBinormalLUT": binormal_zeroed,
	}


static func _pack_curve(out: Dictionary, spline: CatmullSpline, curve_index: int) -> void:
	var segment_count := spline.weights.size()
	out["_CatmullSplinesPointCount"][curve_index] = segment_count + 1
	out["_CatmullSplinesArcLength"][curve_index] = spline.arc_length
	var packed_weights: PackedVector4Array = out["_CatmullSplinesWeights"]
	for s in mini(segment_count, SUB_SPLINE_COUNT):
		for r in 4:
			packed_weights[curve_index * SUB_SPLINE_COUNT * 4 + s * 4 + r] = spline.weights[s][r]
	out["_CatmullSplinesWeights"] = packed_weights
	var packed_distance: PackedFloat32Array = out["_CatmullSplinesDistanceLUT"]
	for i in mini(spline._distance_lut.size(), DISTANCE_COUNT):
		packed_distance[curve_index * DISTANCE_COUNT + i] = spline._distance_lut[i]
	out["_CatmullSplinesDistanceLUT"] = packed_distance
	var packed_binormal: PackedVector3Array = out["_CatmullSplinesBinormalLUT"]
	for i in mini(spline._binormal_lut.size(), BINORMAL_COUNT):
		packed_binormal[curve_index * BINORMAL_COUNT + i] = spline._binormal_lut[i]
	out["_CatmullSplinesBinormalLUT"] = packed_binormal


# -- Unity-name aliases -------------------------------------------------------
# One-liners so a feeder port can be transcribed mechanically from the C#
# (CatmullSpline.cs / CatmullDeformer.cs) call sites.

func SetWeightsFromPoints(new_points) -> CatmullSpline:
	return set_weights_from_points(new_points)


func GenerateDistanceLUT(resolution: int) -> void:
	generate_distance_lut(resolution)


func GenerateBinormalLUT(resolution: int) -> void:
	generate_binormal_lut(resolution)


func GenerateBounds() -> void:
	generate_bounds()


static func GetPosition(weight_block: PackedVector4Array, t: float) -> Vector3:
	return get_position(weight_block, t)


static func GetVelocity(weight_block: PackedVector4Array, t: float) -> Vector3:
	return get_velocity(weight_block, t)


static func GetAcceleration(weight_block: PackedVector4Array, t: float) -> Vector3:
	return get_acceleration(weight_block, t)


func GetPositionFromT(t: float) -> Vector3:
	return get_position_from_t(t)


func GetTangentFromT(t: float) -> Vector3:
	return get_tangent_from_t(t)


func GetVelocityFromT(t: float) -> Vector3:
	return get_velocity_from_t(t)


func GetAccelerationFromT(t: float) -> Vector3:
	return get_acceleration_from_t(t)


func GetBinormalFromT(t: float) -> Vector3:
	return get_binormal_from_t(t)


func GetReferenceFrameFromT(t: float) -> Transform3D:
	return get_reference_frame_from_t(t)


func GetClosestTimeFromPosition(position: Vector3, samples: int = 32) -> float:
	return get_closest_time_from_position(position, samples)


func GetClosestTimeFromPositionFast(position: Vector3, samples: int = 32) -> float:
	return get_closest_time_from_position_fast(position, samples)


func GetDistanceFromSubT(start: int, end: int, sub_t: float) -> float:
	return get_distance_from_subt(start, end, sub_t)
