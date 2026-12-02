extends SceneTree

## Headless gate for MeshTessellator (CPU tessellation utilities).
## Run:
##   godot --headless --path . --script res://tests/tools_test_tessellator.gd
## Prints TESSELLATOR TEST PASS (exit 0) or TESSELLATOR TEST FAIL: <reason>
## (exit 1). Note: during SceneTree._init() the tree is not live, so all work
## happens in _process() behind a one-shot guard; _process must return bool.

const MT: GDScript = preload("res://KoboldKare/Scripts/Tessellation/MeshTessellator.gd")

const EXPECTED_SECTIONS := 7
const NORMAL_EPS := 1e-4
const FLOAT_EPS := 1e-6

var _ran := false


func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	var problems: Array[String] = []
	var done = _run_all(problems)
	if typeof(done) != TYPE_INT or done != EXPECTED_SECTIONS:
		problems.append("test aborted early (%d/%d sections completed)" % [done if typeof(done) == TYPE_INT else 0, EXPECTED_SECTIONS])
	print("== %d problem(s) ==" % problems.size())
	for p in problems:
		print("PROBLEM: ", p)
	if problems.is_empty():
		print("TESSELLATOR TEST PASS")
		quit(0)
	else:
		print("TESSELLATOR TEST FAIL: " + "; ".join(problems))
		quit(1)
	return true


func _run_all(problems: Array[String]) -> int:
	var done := 0
	done += _section_counts(problems)
	done += _section_uv(problems)
	done += _section_normals(problems)
	done += _section_displacement(problems)
	done += _section_refuses(problems)
	done += _section_multisurface(problems)
	done += _section_timing(problems)
	return done


func _section_counts(problems: Array[String]) -> int:
	print("== counts ==")
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	# QuadMesh: 2 source triangles, 5 edges. 1-to-4 midpoint subdivision adds
	# one vertex per edge per level and x4 triangles per level:
	#   L1: 8 tris / 24 idx, verts 4 + 5 = 9
	#   L2: 32 tris / 96 idx, verts 9 + 16 = 25 (16 edges after L1)
	_check_mesh_shape(problems, "quad L1 (default levels arg)", MT.subdivide(quad), 9, 8)
	_check_mesh_shape(problems, "quad L1", MT.subdivide(quad, 1), 9, 8)
	_check_mesh_shape(problems, "quad L2", MT.subdivide(quad, 2), 25, 32)
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	# BoxMesh: 12 source triangles (24 verts, flat-shaded faces). Each face
	# keeps its own vertex grid because face normals are part of the dedup
	# key: per face V0=4 (E=5) -> V1=9 (E=16) -> V2=25, so:
	#   L1: 48 tris / 54 verts, L2: 192 tris / 150 verts.
	_check_mesh_shape(problems, "box L1", MT.subdivide(box, 1), 54, 48)
	_check_mesh_shape(problems, "box L2", MT.subdivide(box, 2), 150, 192)
	# levels < 1 is a no-op passthrough.
	var q0: ArrayMesh = MT.subdivide(quad, 0)
	_check_mesh_shape(problems, "quad L0 passthrough", q0, 4, 2)
	return 1


func _section_uv(problems: Array[String]) -> int:
	print("== uv interpolation ==")
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var q2: ArrayMesh = MT.subdivide(quad, 2)
	var uvs: PackedVector2Array = q2.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var seen := {}
	for uv in uvs:
		seen["%d,%d" % [roundi(uv.x * 1e5), roundi(uv.y * 1e5)]] = true
	var corners := [Vector2(1, 1), Vector2(0, 1), Vector2(1, 0), Vector2(0, 0)]
	var missing := 0
	for c in corners:
		if not seen.has("%d,%d" % [roundi(c.x * 1e5), roundi(c.y * 1e5)]):
			missing += 1
	_expect(problems, "quad L2 keeps the 4 uv corners", missing == 0, "%d corner(s) missing" % missing)
	_expect(problems, "quad L2 keeps center uv (0.5,0.5)", seen.has("50000,50000"), "center missing")
	_expect(problems, "quad L2 keeps edge midpoint uv (0.5,1.0)", seen.has("50000,100000"), "edge midpoint missing")
	return 1


func _section_normals(problems: Array[String]) -> int:
	print("== normals unit length ==")
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	_check_normals_unit(problems, "quad L2", MT.subdivide(quad, 2))
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	_check_normals_unit(problems, "box L1", MT.subdivide(box, 1))
	return 1


func _section_displacement(problems: Array[String]) -> int:
	print("== displacement ==")
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var before: Array = quad.surface_get_arrays(0)
	# Pure callable; the calls array is captured by reference so the lambda
	# can count invocations (Array is a reference type; ints are not).
	var calls := [0]
	var disp := func(v: Vector3, n: Vector3, uv: Vector2) -> Vector3:
		calls[0] += 1
		return v + Vector3(0.0, 0.0, 0.1)
	var moved: ArrayMesh = MT.subdivide_with_displacement(quad, disp, 1)
	var after: Array = quad.surface_get_arrays(0)
	_expect(problems, "input quad not mutated", _arrays_equal(before, after), "input mesh changed")
	var arrays: Array = moved.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var all_moved := true
	for v in verts:
		if absf(v.z - 0.1) > FLOAT_EPS:
			all_moved = false
	_expect(problems, "all %d vertices displaced +z by 0.1" % verts.size(), all_moved and verts.size() == 9, "verts=%d all_moved=%s" % [verts.size(), all_moved])
	_expect(problems, "displacement called once per unique vertex", calls[0] == verts.size(), "calls=%d unique=%d" % [calls[0], verts.size()])
	_expect(problems, "indices stay in range", _indices_in_range(idx, verts.size()), "index out of range")
	# Every vertex moved +0.1, so the subdivided quad is now a flat sheet at
	# z=0.1: AABB position.z must be 0.1 and z extent ~0 (the engine pads its
	# computed AABB by a tiny epsilon; custom_aabb is exact).
	var aabb := moved.get_aabb()
	_expect(problems, "AABB recomputed for displaced sheet", absf(aabb.position.z - 0.1) < FLOAT_EPS and aabb.size.z < 1e-4, "aabb=%s" % aabb)
	var caabb := moved.custom_aabb
	_expect(problems, "mesh custom_aabb recomputed", absf(caabb.position.z - 0.1) < FLOAT_EPS and caabb.size.z < 1e-5, "custom_aabb=%s" % caabb)
	return 1


func _section_refuses(problems: Array[String]) -> int:
	print("== graceful refusal ==")
	# Bare Mesh (no surfaces): must not crash, returns an ArrayMesh.
	var bare := Mesh.new()
	var r_bare: ArrayMesh = MT.subdivide(bare, 1)
	_expect(problems, "Mesh.new() input returns empty ArrayMesh without crash", r_bare is ArrayMesh and r_bare.get_surface_count() == 0, "got %s surfaces=%d" % [r_bare.get_class() if r_bare != null else "null", r_bare.get_surface_count() if r_bare != null else -1])
	# Minimal skinned surface (bones + weights): refused, input returned.
	var skinned := _make_skinned_mesh()
	var r_skinned: ArrayMesh = MT.subdivide(skinned, 1)
	_expect(problems, "skinned mesh refused (input returned unchanged)", r_skinned == skinned, "different mesh returned")
	# Blend shapes: refused, input returned.
	var bs := ArrayMesh.new()
	bs.add_blend_shape("test_shape")
	var r_bs: ArrayMesh = MT.subdivide(bs, 1)
	_expect(problems, "blend-shape mesh refused (input returned unchanged)", r_bs == bs, "different mesh returned")
	return 1


func _section_multisurface(problems: Array[String]) -> int:
	print("== surfaces, names, format, color/uv2 ==")
	var am := ArrayMesh.new()
	var quad := QuadMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, quad.surface_get_arrays(0))
	am.surface_set_name(0, "quadpart")
	# One colored triangle with uv2 and tangents, exercising the optional
	# attribute paths.
	var arrs := []
	arrs.resize(Mesh.ARRAY_MAX)
	arrs[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0)])
	arrs[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1)])
	arrs[Mesh.ARRAY_TANGENT] = PackedFloat32Array([1, 0, 0, 1, 1, 0, 0, 1, 1, 0, 0, 1])
	arrs[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])
	arrs[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])
	arrs[Mesh.ARRAY_COLOR] = PackedColorArray([Color(1, 0, 0, 1), Color(0, 1, 0, 1), Color(0, 0, 1, 1)])
	arrs[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
	am.surface_set_name(1, "tripart")
	var out: ArrayMesh = MT.subdivide(am, 1)
	_expect(problems, "surface count preserved", out.get_surface_count() == 2, "%d" % out.get_surface_count())
	_expect(problems, "surface names preserved", out.surface_get_name(0) == "quadpart" and out.surface_get_name(1) == "tripart", "names=%s,%s" % [out.surface_get_name(0), out.surface_get_name(1)])
	var comp_mask := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_INDEX
	var fmt0: int = out.surface_get_format(0)
	_expect(problems, "quad surface format components preserved", fmt0 & comp_mask == comp_mask and fmt0 & Mesh.ARRAY_FORMAT_COLOR == 0, "fmt=%d" % fmt0)
	var fmt1: int = out.surface_get_format(1)
	var comp_mask1 := comp_mask | Mesh.ARRAY_FORMAT_COLOR | Mesh.ARRAY_FORMAT_TEX_UV2
	_expect(problems, "colored surface format has color+uv2+components", fmt1 & comp_mask1 == comp_mask1, "fmt=%d" % fmt1)
	var tri_arrays: Array = out.surface_get_arrays(1)
	var tri_verts: PackedVector3Array = tri_arrays[Mesh.ARRAY_VERTEX]
	var tri_idx: PackedInt32Array = tri_arrays[Mesh.ARRAY_INDEX]
	_expect(problems, "colored tri subdivides 3->6 verts, 1->4 tris", tri_verts.size() == 6 and tri_idx.size() == 12, "verts=%d idx=%d" % [tri_verts.size(), tri_idx.size()])
	var colors: PackedColorArray = tri_arrays[Mesh.ARRAY_COLOR]
	# Godot stores ARRAY_COLOR as 8-bit RGBA, so lerped values quantize to
	# 1/255 steps (0.5 becomes 127/255 or 128/255); allow one step of drift.
	var col_eps := 1.0 / 255.0 + 1e-6
	var has_rg_mid := false
	for c in colors:
		if absf(c.r - 0.5) < col_eps and absf(c.g - 0.5) < col_eps and absf(c.b) < col_eps:
			has_rg_mid = true
	_expect(problems, "color interpolation (red/green midpoint present)", has_rg_mid and colors.size() == 6, "colors=%d mid=%s" % [colors.size(), has_rg_mid])
	var uv2s: PackedVector2Array = tri_arrays[Mesh.ARRAY_TEX_UV2]
	_expect(problems, "uv2 interpolated (0.5,0 midpoint present)", uv2s.size() == 6 and _has_uv(uv2s, Vector2(0.5, 0.0)), "uv2 count=%d" % uv2s.size())
	var tans: PackedFloat32Array = tri_arrays[Mesh.ARRAY_TANGENT]
	_expect(problems, "tangents kept at 4 floats per vertex", tans.size() == tri_verts.size() * 4, "tangents=%d" % tans.size())
	return 1


func _section_timing(problems: Array[String]) -> int:
	print("== timing (informational) ==")
	var plane := PlaneMesh.new()
	plane.subdivide_width = 49
	plane.subdivide_depth = 49
	var src_tris: int = plane.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
	var t0 := Time.get_ticks_usec()
	var out: ArrayMesh = MT.subdivide(plane, 1)
	var dt_us := Time.get_ticks_usec() - t0
	var out_tris: int = out.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
	print("TIMING: MeshTessellator.subdivide(%d-tri PlaneMesh, 1 level) -> %d tris in %.1f ms" % [src_tris, out_tris, dt_us / 1000.0])
	_expect(problems, "5000-tri plane level 1 -> 20000 tris", src_tris == 5000 and out_tris == 20000, "src=%d out=%d" % [src_tris, out_tris])
	return 1


func _check_mesh_shape(problems: Array[String], label: String, m, want_verts: int, want_tris: int) -> void:
	if m == null:
		_expect(problems, label, false, "returned null")
		return
	if not (m is ArrayMesh):
		_expect(problems, label, false, "returned %s, want ArrayMesh" % m.get_class())
		return
	var am: ArrayMesh = m
	if am.get_surface_count() != 1:
		_expect(problems, label, false, "%d surfaces, want 1" % am.get_surface_count())
		return
	var arrays: Array = am.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var got_tris := idx.size() / 3
	var ok := verts.size() == want_verts and got_tris == want_tris
	_expect(problems, label, ok, "verts=%d (want %d) tris=%d (want %d)" % [verts.size(), want_verts, got_tris, want_tris])


func _check_normals_unit(problems: Array[String], label: String, m: ArrayMesh) -> void:
	var norms: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	var bad := 0
	for n in norms:
		if absf(n.length() - 1.0) > NORMAL_EPS:
			bad += 1
	_expect(problems, "%s: all %d normals unit-length" % [label, norms.size()], bad == 0, "%d non-unit" % bad)


func _expect(problems: Array[String], what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("PASS  %s" % what)
	else:
		problems.append("%s (%s)" % [what, detail])
		print("FAIL  %s (%s)" % [what, detail])


func _indices_in_range(idx: PackedInt32Array, vert_count: int) -> bool:
	for i in idx:
		if i < 0 or i >= vert_count:
			return false
	return true


func _has_uv(uvs: PackedVector2Array, want: Vector2) -> bool:
	for uv in uvs:
		if absf(uv.x - want.x) < 1e-5 and absf(uv.y - want.y) < 1e-5:
			return true
	return false


func _arrays_equal(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i] == null and b[i] == null:
			continue
		if a[i] == null or b[i] == null:
			return false
		if a[i] != b[i]:
			return false
	return true


func _make_skinned_mesh() -> ArrayMesh:
	var am := ArrayMesh.new()
	var arrs := []
	arrs.resize(Mesh.ARRAY_MAX)
	arrs[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, 1, 0)])
	arrs[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1)])
	arrs[Mesh.ARRAY_BONES] = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	arrs[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array([1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0])
	arrs[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var fmt := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS | Mesh.ARRAY_FORMAT_INDEX
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs, [], {}, fmt)
	return am
