extends SceneTree

## Headless gate for the CatmullSpline port (centripetal Catmull-Rom,
## faithful port of PenetrationTech's CatmullSpline.cs).
## Run:
##   godot --headless --path /home/rose/Work/kodot-kare/KodotKare --script res://tests/tools_test_catmull.gd
##
## One-shot: the tree is not live during _init (is_inside_tree() is false even
## after add_child), so all work happens in _process guarded by a `ran` flag;
## returning true quits. Prints per-check PASS/FAIL lines and ends with exactly
## "CATMULL TEST PASS" or "CATMULL TEST FAIL: <reason>". Exit code 0 on pass.

const EPS := 0.000001

var _ran := false
var _failures := 0
var _last_fail := ""

func _check(cond: bool, label: String) -> void:
	if cond:
		print("PASS  %s" % label)
	else:
		_failures += 1
		_last_fail = label
		print("FAIL  %s" % label)

func _check_near(label: String, got: float, want: float, tol: float) -> void:
	_check(absf(got - want) <= tol, "%s (got %.9f want %.9f tol %.6f)" % [label, got, want, tol])

func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	_run_checks()
	if _failures == 0:
		print("CATMULL TEST PASS")
		quit(0)
	else:
		print("CATMULL TEST FAIL: %d check(s) failed, last: %s" % [_failures, _last_fail])
		quit(1)
	return true

func _run_checks() -> void:
	_test_straight_line()
	_test_analytic_cylinder()
	_test_closest_time_recovery(cylinder)
	_test_shader_packing(cylinder)
	_test_hole_t_one_edge(cylinder)
	_test_stub_compat_and_guards()

# -- (a) straight-line 4-point spline ------------------------------------------

var straight: CatmullSpline

func _test_straight_line() -> void:
	print("== (a) straight-line 4-point spline ==")
	straight = CatmullSpline.new()
	straight.set_weights_from_points(PackedVector3Array([
		Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(2, 0, 0), Vector3(3, 0, 0)]))
	_check(straight.get_weights().size() == 3, "3 segments baked from 4 points")
	_check(straight.get_weights()[0][3] == Vector4(0, 0, 0, 0), "weight matrix row 3 is zero (Unity Vector3 w=0 conversion)")
	# Uniform collinear points: each segment is linear in its local t and the
	# segments have equal lengths, so the curve is exactly x = 3t.
	for i in 9:
		var t := float(i) / 8.0
		var expected := Vector3(3.0 * t, 0.0, 0.0)
		_check(straight.get_position_from_t(t).distance_to(expected) < EPS, "position linear at t=%.4f" % t)
	# Unity quirk: the distance LUT's last sample is at t = 31/32 (t = 1 is
	# never sampled), so arc_length is 31/32 of the true 3.0.
	_check_near("arc_length == 31/32 of true length (LUT never samples t=1)", straight.arc_length, 3.0 * 31.0 / 32.0, 1e-6)
	# Interior distances remap through their LUT bucket (expected value derived
	# from the live LUT, mirroring the C# Remap).
	var dlut_a := straight.get_distance_lut()
	var d_probe := 1.44
	var want_t := -1.0
	for i in range(dlut_a.size() - 1):
		if d_probe > dlut_a[i] and d_probe < dlut_a[i + 1]:
			want_t = (d_probe - dlut_a[i]) / (dlut_a[i + 1] - dlut_a[i]) * (1.0 / 32.0) + float(i) / 32.0
	_check(want_t >= 0.0, "probe distance 1.44 falls inside a LUT bucket")
	_check_near("get_time_from_distance(1.44) == bucket remap", straight.get_time_from_distance(d_probe), want_t, 1e-9)
	# A distance exactly equal to a LUT node matches NO bucket (strict > and <)
	# and falls through to Unity's fallback distance/arcLength. On this exact
	# straight line 1.5 == LUT[16], so expect 1.5/2.90625 == 16/31 -- identical
	# to the C#.
	_check_near("get_time_from_distance(1.5) hits the LUT-node fallback (Unity parity)",
		straight.get_time_from_distance(1.5), 1.5 / straight.arc_length, 1e-12)
	# Unity's bucket remap divides by count but multiplies by count-1; it
	# drifts ~0.3% here. Kept faithful (the shaderinc's TimeToDistance has the
	# same math), so only a loose tolerance applies.
	_check_near("get_distance_from_time(0.5) ~= 1.5 (Unity remap slop)", straight.get_distance_from_time(0.5), 1.5, 0.01)
	_check(straight.get_tangent_from_t(0.3).distance_to(Vector3(1, 0, 0)) < EPS, "tangent is +X mid-segment")
	_check(straight.GetPositionFromT(0.25).distance_to(Vector3(0.75, 0, 0)) < EPS, "Unity-name alias GetPositionFromT works")

# -- (b) analytic cylinder (the girth test's mesh axis) -------------------------
# Cylinder along +Z: length 2 (z in [-1, 1]), root at (0,0,-1), forward +Z --
# the same analytic case tools_test_girth.gd bakes. 4 collinear uniform points
# make the spline exactly the straight segment z = -1 + 2t.

var cylinder: CatmullSpline

func _test_analytic_cylinder() -> void:
	print("== (b) analytic cylinder (girth-test axis, length 2 along +Z) ==")
	cylinder = CatmullSpline.new()
	cylinder.set_weights_from_points(PackedVector3Array([
		Vector3(0, 0, -1), Vector3(0, 0, -1.0 / 3.0), Vector3(0, 0, 1.0 / 3.0), Vector3(0, 0, 1)]))
	_check_near("position at t=0 is the root", cylinder.get_position_from_t(0.0).z, -1.0, EPS)
	_check_near("position at t=1 is the tip", cylinder.get_position_from_t(1.0).z, 1.0, EPS)
	var frames_ok := true
	for i in 33:
		var t := float(i) / 32.0
		var tan_v := cylinder.get_tangent_from_t(t)
		var bin_v := cylinder.get_binormal_from_t(t)
		if absf(tan_v.length() - 1.0) > 1e-6 or absf(bin_v.length() - 1.0) > 1e-6 or absf(tan_v.dot(bin_v)) > 1e-6:
			frames_ok = false
			print("  bad frame at t=%f: tangent=%s binormal=%s" % [t, tan_v, bin_v])
	_check(frames_ok, "frames orthonormal (|tangent|=|binormal|=1, dot=0) for t in [0, 1]")
	var frame := cylinder.get_reference_frame_from_t(0.5)
	var basis_ok := true
	# Basis columns (Unity parity: x = binormal, y = normal, z = tangent).
	var columns: Array[Vector3] = [frame.basis.x, frame.basis.y, frame.basis.z]
	for a in 3:
		var ca := columns[a]
		if absf(ca.length() - 1.0) > 1e-6:
			basis_ok = false
		for b in 3:
			if a != b and absf(ca.dot(columns[b])) > 1e-6:
				basis_ok = false
	if columns[2].distance_to(Vector3(0, 0, 1)) > 1e-6:
		basis_ok = false
	if not frame.origin.is_zero_approx():
		basis_ok = false
	_check(basis_ok, "reference frame basis orthonormal, z column == +Z, zero origin (Unity parity)")
	var dlut := cylinder.get_distance_lut()
	var monotonic := dlut.size() == 32
	for i in range(dlut.size() - 1):
		if dlut[i + 1] < dlut[i]:
			monotonic = false
	_check(monotonic, "distance LUT has 32 monotonic samples")
	_check_near("cylinder arc_length == 2 * 31/32", cylinder.arc_length, 2.0 * 31.0 / 32.0, 1e-6)
	var binormal_const := true
	for i in 16:
		if cylinder.get_binormal_lut()[i].distance_to(Vector3(-1, 0, 0)) > 1e-9:
			binormal_const = false
	_check(binormal_const, "binormal LUT is the constant transported frame (-1,0,0) on the straight cylinder")
	_check(cylinder.get_bounds().size() == 3, "per-segment bounds baked lazily via get_bounds()")
	_check(absf(cylinder.get_bounds()[2].end.z - 1.0) < EPS, "last segment bound reaches the curve end")

	# Bent curve: quarter arc in the XZ plane. Parallel transport keeps the
	# binormal perpendicular to the tangent at the baked samples; between
	# samples the (guarded) LUT lerp only bends it slightly.
	var arc := CatmullSpline.new()
	arc.set_weights_from_points(PackedVector3Array([
		Vector3(1, 0, 0), Vector3(0.8660254, 0, 0.5), Vector3(0.5, 0, 0.8660254), Vector3(0, 0, 1)]))
	var worst_dot := 0.0
	var worst_short := 0.0
	for i in 32:
		var t := float(i) / 31.0
		var tan_v := arc.get_tangent_from_t(t).normalized()
		var bin_v := arc.get_binormal_from_t(t)
		worst_short = maxf(worst_short, 1.0 - bin_v.length())
		worst_dot = maxf(worst_dot, absf(tan_v.dot(bin_v.normalized())))
	# Between LUT samples the binormal is a lerp of transported frames: it bends
	# slightly off perpendicular and shortens slightly. Unity C# has the same
	# (worse -- it extrapolates past 1 in the top slice of each bucket). These
	# tolerances pin the guarded lerp's between-sample slop.
	_check(worst_dot < 0.1, "arc transported frames near-perpendicular between samples (worst |dot| %.4f)" % worst_dot)
	_check(worst_short < 0.01, "arc binormals near-unit between samples (worst deficit %.4f)" % worst_short)
	_check(arc.get_binormal_from_t(1.0).length() <= 1.0 + 1e-9, "arc binormal at t=1 not extrapolated past the LUT")

# -- (c) closest-time recovery --------------------------------------------------

func _test_closest_time_recovery(spline: CatmullSpline) -> void:
	print("== (c) GetClosestTimeFromPosition recovers known t on the cylinder ==")
	# Grid-aligned interior points recover exactly (samples are i/32).
	for t_known in [0.0, 0.25, 0.5, 0.75]:
		var query := spline.get_position_from_t(t_known)
		_check_near("closest time for on-curve t=%.3f" % t_known,
			spline.get_closest_time_from_position(query), t_known, EPS)
	# The sample grid never probes t = 1, so the closest recoverable time to
	# t = 1 is the last grid sample 31/32 (Unity quirk kept).
	_check_near("closest time for t=1.0 lands on last grid sample 31/32",
		spline.get_closest_time_from_position(spline.get_position_from_t(1.0)), 31.0 / 32.0, EPS)
	_check_near("closest time for off-axis point at z=0 (t=0.5)",
		spline.get_closest_time_from_position(Vector3(0.1, 0.0, 0.0)), 0.5, EPS)
	for t_known in [0.25, 0.5, 0.75]:
		var query := spline.get_position_from_t(t_known)
		_check_near("closest FAST time for on-curve t=%.3f" % t_known,
			spline.get_closest_time_from_position_fast(query), t_known, 1.0 / 96.0 + EPS)
	_check_near("closest FAST time for t=1.0 lands on last segment sample",
		spline.get_closest_time_from_position_fast(spline.get_position_from_t(1.0)),
		(31.0 / 32.0) / 3.0 + 2.0 / 3.0, EPS)

# -- (d) pack_for_shader -> shaderinc uniform arrays ----------------------------

func _test_shader_packing(spline: CatmullSpline) -> void:
	print("== (d) pack_for_shader maps onto penetration_deform.gdshaderinc uniforms ==")
	var packed := spline.pack_for_shader(0)
	var weights_packed: PackedVector4Array = packed["_CatmullSplinesWeights"]
	var dlut_packed: PackedFloat32Array = packed["_CatmullSplinesDistanceLUT"]
	var blut_packed: PackedVector3Array = packed["_CatmullSplinesBinormalLUT"]
	var counts_packed: PackedInt32Array = packed["_CatmullSplinesPointCount"]
	var arcs_packed: PackedFloat32Array = packed["_CatmullSplinesArcLength"]
	_check(weights_packed.size() == 128, "_CatmullSplinesWeights sized 128 vec4 (4 curves * 8 segments * 4 rows)")
	_check(dlut_packed.size() == 128, "_CatmullSplinesDistanceLUT sized 128 floats (4 curves * 32)")
	_check(blut_packed.size() == 64, "_CatmullSplinesBinormalLUT sized 64 vec3 (4 curves * 16)")
	_check(counts_packed.size() == 4, "_CatmullSplinesPointCount sized 4 ints")
	_check(arcs_packed.size() == 4, "_CatmullSplinesArcLength sized 4 floats")
	_check(counts_packed[0] == 4, "slot 0 pointCount == segments + 1 == 4")
	# tol 1e-6: the packed slot is float32 (PackedFloat32Array, half-ulp ~6e-8
	# at this magnitude) while arc_length is a float64 accumulator.
	_check_near("slot 0 arcLength", arcs_packed[0], spline.arc_length, 1e-6)
	_check(counts_packed[1] == 0 and counts_packed[2] == 0 and counts_packed[3] == 0, "unused point-count slots zeroed")
	var lut_match := true
	var blut_match := true
	for i in 32:
		if dlut_packed[i] != spline.get_distance_lut()[i]:
			lut_match = false
	for i in 16:
		if blut_packed[i] != spline.get_binormal_lut()[i]:
			blut_match = false
	_check(lut_match and blut_match, "slot 0 LUT blocks match the live LUTs")
	_check(dlut_packed[32] == 0.0 and blut_packed[16] == Vector3.ZERO, "slots 1..3 blocks stay zeroed")

	# Roundtrip: rebuild the column-major mat4 exactly like the shaderinc's
	# SampleCurveSegmentPosition, using the shader's GetCurveSegment math, and
	# compare position AND velocity against the CPU sampler.
	var roundtrip_ok := true
	for i in 33:
		var t := float(i) / 32.0
		# shaderinc GetCurveSegment with pointCount 4; the CPU port clamps to
		# segment count - 1 like Unity C# (the shaderinc clamps to pointCount-1
		# instead and reads the zeroed 4th block at t=1 -- known shader-side quirk).
		var segment := clampi(floori(t * 3.0), 0, 2)
		var sub_t := (t - float(segment) / 3.0) * 3.0
		var idx := segment * 4
		var row0 := weights_packed[idx]
		var row1 := weights_packed[idx + 1]
		var row2 := weights_packed[idx + 2]
		var row3 := weights_packed[idx + 3]
		# Godot's Projection(Vector4, ...) takes columns like GLSL mat4(vec4...),
		# so Projection * Vector4 == the shaderinc's mat * vec4 == Unity mul(mat, v).
		var mat := Projection(
			Vector4(row0.x, row1.x, row2.x, row3.x),
			Vector4(row0.y, row1.y, row2.y, row3.y),
			Vector4(row0.z, row1.z, row2.z, row3.z),
			Vector4(row0.w, row1.w, row2.w, row3.w))
		var pos := mat * Vector4(1.0, sub_t, sub_t * sub_t, sub_t * sub_t * sub_t)
		var vel := mat * Vector4(0.0, 1.0, 2.0 * sub_t, 3.0 * sub_t * sub_t)
		# tol 1e-5: the packed rows and Godot's Projection are float32 (like the
		# GPU), while the CPU sampler accumulates in float64; they must agree to
		# float32 precision, not bit-exactly.
		if Vector3(pos.x, pos.y, pos.z).distance_to(spline.get_position_from_t(t)) > 1e-5:
			roundtrip_ok = false
		if Vector3(vel.x, vel.y, vel.z).distance_to(spline.get_velocity_from_t(t)) > 1e-5:
			roundtrip_ok = false
	_check(roundtrip_ok, "packed weights roundtrip through the shader's column-wise mat4 (position + velocity, float32 precision)")

	# Multi-curve pack: slots are per-curve, exactly as the runtime feeder will
	# fill _CatmullSplines* for up to 4 penetrators.
	var multi := CatmullSpline.pack_curves_for_shader([spline, straight])
	var multi_counts: PackedInt32Array = multi["_CatmullSplinesPointCount"]
	_check(multi_counts[0] == 4 and multi_counts[1] == 4, "pack_curves_for_shader fills slots 0 and 1")
	_check(multi_counts[2] == 0 and multi_counts[3] == 0, "slots 2 and 3 stay zeroed")
	var multi_dlut: PackedFloat32Array = multi["_CatmullSplinesDistanceLUT"]
	var slot1_match := true
	for i in 32:
		if multi_dlut[32 + i] != straight.get_distance_lut()[i]:
			slot1_match = false
	_check(slot1_match, "slot 1 distance LUT block belongs to the second spline")
	var slot2_weights: PackedVector4Array = multi["_CatmullSplinesWeights"]
	_check(slot2_weights[64] == Vector4.ZERO and slot2_weights[127] == Vector4.ZERO, "slot 2/3 weight blocks zeroed")

# -- (e) holeT = 1.0 edge behavior ----------------------------------------------

func _test_hole_t_one_edge(spline: CatmullSpline) -> void:
	print("== (e) holeT = 1.0 binormal guard ==")
	var at_one := spline.get_binormal_from_t(1.0)
	_check(at_one.distance_to(spline.get_binormal_lut()[15]) < 1e-12,
		"get_binormal_from_t(1.0) returns the last LUT entry (guarded: no OOB read, no extrapolation)")
	_check(is_finite(at_one.x) and is_finite(at_one.y) and is_finite(at_one.z), "binormal at t = 1.0 is finite")

# -- (f) stub-compat + degenerate guards ----------------------------------------

func _test_stub_compat_and_guards() -> void:
	print("== (f) stub-compat callers + degenerate guards ==")
	# FluidStream.gd assigns spline.points directly (Array[Vector3]).
	var via_points := CatmullSpline.new()
	via_points.points = [Vector3(0, 0, 0), Vector3(0, 2, 0), Vector3(0, 4, 0)]
	_check_near("points property setter rebakes (get_total_length)", via_points.get_total_length(), 4.0 * 31.0 / 32.0, 1e-6)
	_check(via_points.get_position_from_t(0.5).distance_to(Vector3(0, 2, 0)) < EPS, "points property setter: knot sampled at t = 0.5")
	# Penetrable.gd passes a PackedVector3Array.
	var from_packed := CatmullSpline.new()
	from_packed.set_weights_from_points(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0, 5)]))
	_check_near("PackedVector3Array accepted", from_packed.get_position_from_t(1.0).z, 5.0, 1e-6)
	# Unity throws on unbaked/degenerate splines; the port guards them.
	var empty := CatmullSpline.new()
	_check(empty.get_position_from_t(0.5) == Vector3.ZERO, "empty spline samples zero position")
	_check(empty.get_velocity_from_t(0.5) == Vector3.ZERO, "empty spline samples zero velocity")
	_check(empty.get_binormal_from_t(0.0) == Vector3.ZERO, "empty spline samples zero binormal")
	_check(empty.get_distance_from_time(0.5) == 0.0, "empty spline distance 0")
	# Unity keeps this one faithful: distance/arcLength = 0.5/0 -> INF (no crash).
	_check(is_inf(empty.get_time_from_distance(0.5)), "empty spline time INF (Unity distance/arcLength parity)")
	_check(empty.get_distance_from_subt(0, 1, 0.5) == 0.0, "empty spline GetDistanceFromSubT 0")
	_check(empty.arc_length == 0.0, "empty spline arcLength 0")
	empty.set_weights_from_points(PackedVector3Array([Vector3(1, 2, 3)]))
	_check(empty.get_position_from_t(0.0) == Vector3.ZERO, "single point bakes no segments; samples zero")
	_check(empty.get_reference_frame_from_t(0.5).origin == Vector3.ZERO, "degenerate reference frame still finite/zero-origin")
