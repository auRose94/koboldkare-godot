extends SceneTree

## Headless gate for HoleTBaker (the port of PenetrationTech's
## ProceduralDeformationEditor "Bake All..." UV2 holeT bake).
## Run:
##   godot --headless --path /home/rose/Work/kodot-kare/KodotKare --script res://tests/tools_test_holetbake.gd
##
## One-shot: the tree is not live during _init (is_inside_tree() is false even
## after add_child), so all work happens in _process guarded by a `ran` flag;
## returning true quits. Prints per-check PASS/FAIL lines and ends with exactly
## "HOLETBAKE TEST PASS" or "HOLETBAKE TEST FAIL: <reason>". Exit code 0 on
## pass. HoleTBaker is loaded by path (preload) instead of its global
## class_name because a brand-new class_name only reaches the headless global
## class cache after an editor scan.

const Baker := preload("res://addons/com.naelstrof.penetrationtech/HoleTBaker.gd")

# Straight splines along an axis, control points 1 apart, 4 points each.
# Collinear uniform control points make each spline exactly position(t) = 3t
# along its axis (same property tools_test_catmull.gd pins), so a vertex at
# axis coordinate z has holeT z / 3.
const SPLINE_POINTS_Z: PackedVector3Array = [
	Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, 2), Vector3(0, 0, 3)]
const SPLINE_POINTS_X: PackedVector3Array = [
	Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(2, 0, 0), Vector3(3, 0, 0)]
const SPLINE_POINTS_Y: PackedVector3Array = [
	Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 2, 0), Vector3(0, 3, 0)]
const SPLINE_POINTS_DIAG: PackedVector3Array = [
	Vector3(0, 0, 0), Vector3(1, 1, 0), Vector3(2, 2, 0), Vector3(3, 3, 0)]

# Test triangle vertices sit at known distances along +Z (and +X for slot 1):
# holeT = axis coordinate / 3. All expected values are exact 256-sample grid
# points (0.25, 0.5, 0.75), so Unity's coarse grid recovers them exactly.
const TEST_VERTS: PackedVector3Array = [
	Vector3(0.75, 0.0, 0.75), Vector3(1.5, 0.0, 1.5), Vector3(0.75, 0.0, 2.25)]
const WANT_T_Z: PackedFloat32Array = [0.25, 0.5, 0.75]
const WANT_T_X: PackedFloat32Array = [0.25, 0.5, 0.25]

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

func _packed_vec3_near(a: PackedVector3Array, b: PackedVector3Array, tol: float) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i].distance_to(b[i]) > tol:
			return false
	return true

func _packed_float_near(a: PackedFloat32Array, b: PackedFloat32Array, tol: float) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if absf(a[i] - b[i]) > tol:
			return false
	return true

func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	_run_checks()
	if _failures == 0:
		print("HOLETBAKE TEST PASS")
		quit(0)
	else:
		print("HOLETBAKE TEST FAIL: %d check(s) failed, last: %s" % [_failures, _last_fail])
		quit(1)
	return true

func _run_checks() -> void:
	var spline_z := CatmullSpline.new()
	spline_z.set_weights_from_points(SPLINE_POINTS_Z)
	var spline_x := CatmullSpline.new()
	spline_x.set_weights_from_points(SPLINE_POINTS_X)

	var mesh := _make_test_mesh()
	var single := Baker.bake_uv2(mesh, [spline_z])
	_test_single_spline_bake(mesh, single)
	var dual := Baker.bake_uv2(mesh, [spline_z, spline_x])
	_test_two_spline_bake(dual)
	_test_input_unmutated(mesh)
	_test_preservation(mesh, dual)
	_test_four_spline_clamp(mesh, spline_z, spline_x)
	_test_smoothing_refinement(spline_z)
	_test_bake_report(mesh, spline_z, spline_x)
	_test_guards(mesh, spline_z, single)

# -- fixtures ------------------------------------------------------------------

## 3-vertex triangle with normals, tangents, colors, one blend shape, a
## surface name and a material -- everything the bake must carry over.
## NOTE: Godot rejects a blend shape whose arrays don't carry Vertex, Normal
## and Tangent in the same format as the main arrays, so the shape carries
## all three (delta normals/tangents zero here).
func _make_test_mesh() -> ArrayMesh:
	var normals := PackedVector3Array([
		Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0)])
	var tangents := PackedFloat32Array([
		1.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = TEST_VERTS
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray([
		Color(1, 0, 0, 1), Color(0, 1, 0, 1), Color(0, 0, 1, 1)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(0.75, 0.1, 0.75), Vector3(1.5, 0.0, 1.5), Vector3(0.75, 0.0, 2.25)])
	shape[Mesh.ARRAY_NORMAL] = normals
	shape[Mesh.ARRAY_TANGENT] = tangents
	var mesh := ArrayMesh.new()
	mesh.resource_name = "HoleTTestPlane"
	mesh.add_blend_shape("testshape")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [shape])
	mesh.surface_set_name(0, "tri")
	var material := StandardMaterial3D.new()
	material.resource_name = "testmat"
	mesh.surface_set_material(0, material)
	return mesh

# -- (a) single spline: slot 0 written, slot 1 stays zero ----------------------

func _test_single_spline_bake(mesh: ArrayMesh, single: ArrayMesh) -> void:
	print("== (a) straight +Z spline, one penetrator slot ==")
	_check(single != null, "bake_uv2 returns a mesh")
	if single == null:
		return
	_check(single != mesh, "bake returns a NEW ArrayMesh (input not swapped)")
	_check(single.resource_name == "HoleTTestPlane(Clone)", "baked mesh named with Unity's \"(Clone)\" suffix (got \"%s\")" % single.resource_name)
	var uv2: PackedVector2Array = single.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	_check(uv2 is PackedVector2Array, "UV2 is a PackedVector2Array (Godot's hard 2-component limit)")
	_check(uv2.size() == 3, "UV2 covers every vertex")
	var t_ok := true
	for i in 3:
		if absf(uv2[i].x - WANT_T_Z[i]) > EPS:
			t_ok = false
	_check(t_ok, "UV2.x == closest time on the straight spline (distance/length) per vertex")
	var grid_ok := true
	for i in 3:
		if absf(uv2[i].x * 256.0 - roundf(uv2[i].x * 256.0)) > 1e-9:
			grid_ok = false
	_check(grid_ok, "smoothing 1.0 snaps holeT to Unity's i/256 sample grid")
	var slot1_ok := true
	for i in 3:
		if uv2[i].y != 0.0:
			slot1_ok = false
	_check(slot1_ok, "slot beyond available splines stays 0 (Unity pads missing slots with zero)")

# -- (b) two splines: UV2.x slot 0, UV2.y slot 1 -------------------------------

func _test_two_spline_bake(dual: ArrayMesh) -> void:
	print("== (b) two splines: slot 0 -> UV2.x, slot 1 -> UV2.y ==")
	if dual == null:
		_check(false, "two-spline bake returned a mesh")
		return
	var uv2: PackedVector2Array = dual.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var x_ok := true
	var y_ok := true
	for i in 3:
		if absf(uv2[i].x - WANT_T_Z[i]) > EPS:
			x_ok = false
		if absf(uv2[i].y - WANT_T_X[i]) > EPS:
			y_ok = false
	_check(x_ok, "UV2.x still belongs to spline 0")
	_check(y_ok, "UV2.y belongs to spline 1 (one holeT per slot, packed into the vec2)")

# -- (c) input mesh unmutated ---------------------------------------------------

func _test_input_unmutated(mesh: ArrayMesh) -> void:
	print("== (c) input mesh unmutated ==")
	var arrays: Array = mesh.surface_get_arrays(0)
	_check(arrays[Mesh.ARRAY_VERTEX] == TEST_VERTS, "input vertices unchanged")
	_check(arrays[Mesh.ARRAY_TEX_UV2] == null, "input still has no UV2 attribute")
	_check(mesh.resource_name == "HoleTTestPlane", "input resource_name unchanged")
	_check(mesh.get_surface_count() == 1, "input surface count unchanged")
	# Normals go through Godot's octahedral compression: roundtrip drifts
	# ~1.5e-5, so compare with tolerance, not literal equality.
	_check(_packed_vec3_near(mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL], PackedVector3Array([
		Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0)]), 0.0001), "input normals unchanged (within octahedral compression drift)")

# -- (d) attribute preservation -------------------------------------------------

func _test_preservation(mesh: ArrayMesh, dual: ArrayMesh) -> void:
	print("== (d) normals/tangents/colors/skin-side attributes preserved ==")
	if dual == null:
		_check(false, "preservation: dual bake missing")
		return
	var src: Array = mesh.surface_get_arrays(0)
	var out: Array = dual.surface_get_arrays(0)
	_check(out[Mesh.ARRAY_VERTEX] == src[Mesh.ARRAY_VERTEX], "baked vertices identical to source (bake writes UV2, never positions)")
	_check(_packed_vec3_near(out[Mesh.ARRAY_NORMAL], src[Mesh.ARRAY_NORMAL], 0.0001), "normals preserved (within octahedral compression drift)")
	_check(_packed_float_near(out[Mesh.ARRAY_TANGENT], src[Mesh.ARRAY_TANGENT], 0.0001), "tangents preserved (within octahedral compression drift)")
	_check(out[Mesh.ARRAY_COLOR] == src[Mesh.ARRAY_COLOR], "vertex colors preserved")
	_check(out[Mesh.ARRAY_INDEX] == src[Mesh.ARRAY_INDEX], "index buffer preserved")
	_check(dual.surface_get_name(0) == "tri", "surface name preserved")
	_check(dual.surface_get_material(0) == mesh.surface_get_material(0), "surface material preserved")
	_check(dual.get_blend_shape_count() == 1, "blend shape registry preserved")
	if dual.get_blend_shape_count() == 1:
		_check(dual.get_blend_shape_name(0) == "testshape", "blend shape name preserved")
		var src_shapes: Array = mesh.surface_get_blend_shape_arrays(0)
		var out_shapes: Array = dual.surface_get_blend_shape_arrays(0)
		_check(out_shapes.size() == src_shapes.size() and not out_shapes.is_empty(), "blend shape array list preserved")
		if out_shapes.size() == src_shapes.size() and not out_shapes.is_empty():
			_check(out_shapes[0][Mesh.ARRAY_VERTEX] == src_shapes[0][Mesh.ARRAY_VERTEX], "blend shape vertex deltas preserved")

	# Two surfaces: bake must carry both (and write UV2 on each).
	var two := ArrayMesh.new()
	two.resource_name = "HoleTTestTwoSurf"
	var arrays_a := []
	arrays_a.resize(Mesh.ARRAY_MAX)
	arrays_a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0.75, 0, 0.75), Vector3(1.5, 0, 1.5), Vector3(0.75, 0, 2.25)])
	var arrays_b := []
	arrays_b.resize(Mesh.ARRAY_MAX)
	arrays_b[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0.75, 1, 0.75), Vector3(1.5, 1, 1.5), Vector3(0.75, 1, 2.25)])
	two.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_a)
	two.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_b)
	var baked_two := Baker.bake_uv2(two, [CatmullSpline.new()])
	if baked_two == null:
		_check(false, "two-surface bake returned a mesh")
	else:
		_check(baked_two.get_surface_count() == 2, "surface count preserved across the bake")
		var b_uv2: PackedVector2Array = baked_two.surface_get_arrays(1)[Mesh.ARRAY_TEX_UV2]
		_check(b_uv2 is PackedVector2Array and b_uv2.size() == 3, "UV2 written on the second surface too")

# -- (e) 4-spline clamp behavior ------------------------------------------------

func _test_four_spline_clamp(mesh: ArrayMesh, spline_z: CatmullSpline, spline_x: CatmullSpline) -> void:
	print("== (e) 4-spline clamp: Godot UV2 only holds slots 0..1 ==")
	var spline_y := CatmullSpline.new()
	spline_y.set_weights_from_points(SPLINE_POINTS_Y)
	var spline_diag := CatmullSpline.new()
	spline_diag.set_weights_from_points(SPLINE_POINTS_DIAG)
	var four := Baker.bake_uv2(mesh, [spline_z, spline_x, spline_y, spline_diag])
	if four == null:
		_check(false, "4-spline bake returns a mesh (extra slots ignored, not fatal)")
		return
	var uv2: PackedVector2Array = four.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var x_ok := true
	var y_ok := true
	for i in 3:
		if absf(uv2[i].x - WANT_T_Z[i]) > EPS:
			x_ok = false
		if absf(uv2[i].y - WANT_T_X[i]) > EPS:
			y_ok = false
	_check(x_ok and y_ok, "4-spline bake writes slots 0..1 correctly, extra splines ignored")
	var report: Dictionary = Baker.bake_report(mesh, [spline_z, spline_x, spline_y, spline_diag])
	_check(report["slot_count"] == 2, "report slot_count == 2 under a 4-spline request (UV2 vec2 limit)")
	_check(report["ignored_spline_count"] == 2, "report counts 2 ignored splines (Unity would pack all 4 into TEXCOORD2.xyzw)")
	_check(report["per_slot"].size() == 2, "report produces exactly 2 slot diagnostics")

# -- (f) smoothing refinement passes --------------------------------------------

func _test_smoothing_refinement(spline_z: CatmullSpline) -> void:
	print("== (f) smoothing: coarse grid snap vs refined passes ==")
	var off_grid := ArrayMesh.new()
	off_grid.resource_name = "HoleTOffGrid"
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	# t = 1/3, 11/30, 0.4 -- none of these are on Unity's i/256 grid.
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(0, 0, 1.0), Vector3(0, 0, 1.1), Vector3(0, 0, 1.2)])
	off_grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var want_t := PackedFloat32Array([1.0 / 3.0, 11.0 / 30.0, 0.4])
	var coarse := Baker.bake_uv2(off_grid, [spline_z], 1.0)
	var refined := Baker.bake_uv2(off_grid, [spline_z], 2.0)
	if coarse == null or refined == null:
		_check(false, "smoothing bakes return meshes")
		return
	var coarse_uv2: PackedVector2Array = coarse.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var refined_uv2: PackedVector2Array = refined.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
	var coarse_worst := 0.0
	var refined_worst := 0.0
	for i in 3:
		coarse_worst = maxf(coarse_worst, absf(coarse_uv2[i].x - want_t[i]))
		refined_worst = maxf(refined_worst, absf(refined_uv2[i].x - want_t[i]))
	_check(coarse_worst > 0.001, "coarse 256-grid holeT stair-steps off-grid vertices (worst error %.6f)" % coarse_worst)
	_check(refined_worst < 0.0001, "one refinement pass (smoothing 2.0) lands within 1e-4 of the true t (worst error %.8f)" % refined_worst)
	var clamped_ok := true
	for i in 3:
		if refined_uv2[i].x > 255.0 / 256.0 or refined_uv2[i].x < 0.0:
			clamped_ok = false
	_check(clamped_ok, "refined holeT clamped to Unity's reachable domain [0, 255/256] (stays under the shaderinc's t=1.0 bug)")

# -- (g) bake_report ------------------------------------------------------------

func _test_bake_report(mesh: ArrayMesh, spline_z: CatmullSpline, spline_x: CatmullSpline) -> void:
	print("== (g) bake_report diagnostics ==")
	var report: Dictionary = Baker.bake_report(mesh, [spline_z, spline_x])
	_check(report["surface_count"] == 1, "report surface_count == 1")
	_check(report["vertex_count"] == 3, "report vertex_count == 3")
	_check(report["vertex_counts"] == PackedInt32Array([3]), "report per-surface vertex counts")
	_check(report["slot_count"] == 2 and report["ignored_spline_count"] == 0, "report slot accounting")
	_check(report["bakeable_slot_count"] == 2, "report states Godot's 2-slot UV2 limit")
	_check(report["per_slot"].size() == 2, "one diagnostic block per slot")
	if report["per_slot"].size() == 2:
		var slot0: Dictionary = report["per_slot"][0]
		var slot1: Dictionary = report["per_slot"][1]
		_check_near("slot 0 t_min", slot0["t_min"], 0.25, EPS)
		_check_near("slot 0 t_max", slot0["t_max"], 0.75, EPS)
		_check_near("slot 0 closest distance min (0.75 off-axis)", slot0["distance_min"], 0.75, EPS)
		_check_near("slot 0 closest distance max (1.5 off-axis)", slot0["distance_max"], 1.5, EPS)
		_check(slot0["far_vertex_count"] == 1, "default threshold 1.0 flags 1 far vertex on slot 0")
		_check_near("slot 0 far_max_distance", slot0["far_max_distance"], 1.5, EPS)
		_check_near("slot 1 t_max", slot1["t_max"], 0.5, EPS)
		# Slot 1 (X-axis spline) perpendicular distances are |z| = 0.75, 1.5,
		# 2.25, so two vertices clear the default 1.0 threshold.
		_check(slot1["far_vertex_count"] == 2, "default threshold 1.0 flags 2 far vertices on slot 1")
	var tight: Dictionary = Baker.bake_report(mesh, [spline_z, spline_x], 0.1)
	_check(tight["per_slot"][0]["far_vertex_count"] == 3 and tight["per_slot"][1]["far_vertex_count"] == 3,
		"tight threshold 0.1 flags every off-axis vertex (no close point)")
	var nulled: Dictionary = Baker.bake_report(mesh, [spline_z, null])
	_check(nulled["slot_count"] == 1 and nulled["null_spline_count"] == 1 and nulled["ignored_spline_count"] == 0,
		"report counts null spline entries instead of crashing")

# -- (h) guards -----------------------------------------------------------------

func _test_guards(mesh: ArrayMesh, spline_z: CatmullSpline, single: ArrayMesh) -> void:
	print("== (h) double-bake and input guards (Unity exceptions -> null) ==")
	_check(Baker.bake_uv2(null, [spline_z]) == null, "null mesh -> null")
	var clone := ArrayMesh.new()
	clone.resource_name = "AlreadyBaked(Clone)"
	clone.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _bare_arrays())
	_check(Baker.bake_uv2(clone, [spline_z]) == null, "mesh named \"...(Clone)\" refused (Unity double-bake guard)")
	_check(Baker.bake_uv2(single, [spline_z]) == null, "re-baking a bake output refused (output carries the Clone name)")
	_check(Baker.bake_uv2(mesh, [spline_z, null]) == null, "null spline entry -> null (Unity's Penetrables nulls exception)")
	_check(Baker.bake_uv2(mesh, [42]) == null, "non-CatmullSpline entry -> null")
	var no_splines := Baker.bake_uv2(mesh, [])
	if no_splines == null:
		_check(false, "empty splines list still returns a (zeroed) mesh, like Unity's empty Penetrables loop")
	else:
		var uv2: PackedVector2Array = no_splines.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var zeros := true
		for i in 3:
			if uv2[i] != Vector2.ZERO:
				zeros = false
		_check(zeros, "empty splines list bakes UV2 zeros")
	var empty := ArrayMesh.new()
	empty.resource_name = "EmptyMesh"
	_check(Baker.bake_uv2(empty, [spline_z]) != null and Baker.bake_uv2(empty, [spline_z]).get_surface_count() == 0, "0-surface mesh bakes to a 0-surface mesh")
	var empty_report: Dictionary = Baker.bake_report(null, [])
	_check(empty_report.has("error"), "bake_report(null) returns an error field, no crash")
	var degenerate := CatmullSpline.new()
	degenerate.set_weights_from_points(PackedVector3Array([Vector3(1, 2, 3)]))
	var deg_bake := Baker.bake_uv2(mesh, [degenerate])
	if deg_bake == null:
		_check(false, "degenerate (no-segment) spline bakes without crashing")
	else:
		var deg_uv2: PackedVector2Array = deg_bake.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		_check(deg_uv2[0] == Vector2.ZERO, "degenerate spline bakes holeT 0 (guarded port, Unity would throw)")

func _bare_arrays() -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	return arrays
