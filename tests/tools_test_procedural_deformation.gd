extends SceneTree

## Headless gate for the ProceduralDeformation runtime feeder (port of
## PenetrationTech's ProceduralDeformation.cs -- the P0 component that feeds
## KoboldKare/Shaders/penetration_deform.gdshaderinc its flattened uniforms).
## Run:
##   godot --headless --path /home/rose/Work/kodot-kare/KodotKare --script res://tests/tools_test_procedural_deformation.gd
##
## One-shot: the tree is not live during _init (SceneTree._process IS the main
## loop callback and runs before node processing), so all work happens in
## _process guarded by a `ran` flag; returning true quits. The rig (two
## MeshInstance3Ds sharing one BoxMesh + ShaderMaterial using
## penetration_deform_reference.gdshader) is built in code, a hand-built
## CatmullSpline curve is fed to the feeder through the direct-data fallback
## path (Penetrator/Penetrable are still stubs), one frame of data is applied
## explicitly, and the bound shader parameters are asserted. The feeder's
## apply_deformation() is called directly instead of waiting on the node's
## own _process so the assertions are deterministic.
##
## Prints exactly "PROCDEFORM TEST PASS" (exit 0) or
## "PROCDEFORM TEST FAIL: <reason>" (exit 1).

const EPS := 0.000001
const REFERENCE_SHADER := "res://KoboldKare/Shaders/penetration_deform_reference.gdshader"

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

func _process(_delta: float) -> bool:
	if _ran:
		return true
	_ran = true
	_run_checks()
	if _failures == 0:
		print("PROCDEFORM TEST PASS")
		quit(0)
	else:
		print("PROCDEFORM TEST FAIL: %d check(s) failed, last: %s" % [_failures, _last_fail])
		quit(1)
	return true

func _run_checks() -> void:
	print("== (a) reference shader loads ==")
	var shader: Shader = load(REFERENCE_SHADER)
	_check(shader != null, "penetration_deform_reference.gdshader loads")
	if shader == null:
		return

	print("== (b) build the rig in code ==")
	# One BoxMesh + one ShaderMaterial shared by TWO MeshInstance3Ds: the exact
	# crosstalk setup the feeder's per-instance material contract exists for.
	var shared_material := ShaderMaterial.new()
	shared_material.shader = shader
	var shared_mesh := BoxMesh.new()
	shared_mesh.material = shared_material
	var rig := Node3D.new()
	rig.name = "ProcDeformRig"
	root.add_child(rig)
	var target_a := MeshInstance3D.new()
	target_a.name = "TargetA"
	target_a.mesh = shared_mesh
	rig.add_child(target_a)
	var target_b := MeshInstance3D.new()
	target_b.name = "TargetB"
	target_b.mesh = shared_mesh
	rig.add_child(target_b)

	var feeder := ProceduralDeformation.new()
	feeder.name = "Feeder"
	feeder.render_targets = [NodePath("../TargetA"), NodePath("../TargetB")]
	# Hand-built curve: straight +Z cylinder, length 2 (the catmull test's
	# analytic case; its binormal LUT is the constant (-1,0,0) parallel frame,
	# which pins exact InitialRight/InitialUp values below).
	var curve := CatmullSpline.new()
	curve.set_weights_from_points(PackedVector3Array([
		Vector3(0, 0, -1), Vector3(0, 0, -1.0 / 3.0), Vector3(0, 0, 1.0 / 3.0), Vector3(0, 0, 1)]))
	feeder.direct_curves = [curve]
	feeder.direct_world_dick_length = 2.0
	feeder.direct_world_distance = 0.5
	feeder.direct_girth_scale_factor = 1.0
	feeder.direct_angle = 0.0
	rig.add_child(feeder)

	print("== (c) apply binds only per-instance material slots ==")
	feeder.apply_deformation()
	_check(shared_material.get_shader_parameter("_CatmullSplinesPointCount") == null,
		"shared mesh-level material untouched (no instance slots yet: no crosstalk channel)")

	print("== (d) make_unique_materials gives each target its own instance ==")
	var made := feeder.make_unique_materials()
	_check(made == 2, "make_unique_materials migrated 2 mesh-level materials")
	var dup_a := target_a.get_surface_override_material(0) as ShaderMaterial
	var dup_b := target_b.get_surface_override_material(0) as ShaderMaterial
	_check(dup_a != null and dup_b != null, "both targets have duplicated surface override materials")
	if dup_a == null or dup_b == null:
		return
	_check(dup_a is ShaderMaterial and dup_b is ShaderMaterial, "duplicated materials are ShaderMaterials")
	_check(dup_a != dup_b and dup_a != shared_material and dup_b != shared_material,
		"each render target owns a distinct material instance")

	print("== (e) apply pushes the flattened uniform set ==")
	feeder.apply_deformation()

	var raw_counts: Variant = dup_a.get_shader_parameter("_CatmullSplinesPointCount")
	_check(raw_counts is PackedInt32Array, "_CatmullSplinesPointCount present (PackedInt32Array)")
	var counts_a := raw_counts as PackedInt32Array
	_check(counts_a.size() == 4 and counts_a[0] > 0,
		"_CatmullSplinesPointCount sized 4, slot 0 > 0 (%s)" % [counts_a[0] if counts_a.size() > 0 else -1])
	_check(counts_a.size() == 4 and counts_a[0] == 4, "slot 0 point count == 4 (3 segments + 1)")
	_check(counts_a.size() == 4 and counts_a[1] == 0 and counts_a[2] == 0 and counts_a[3] == 0,
		"unused point-count slots zeroed (blend 0 => shader skips them)")

	var raw_weights: Variant = dup_a.get_shader_parameter("_CatmullSplinesWeights")
	_check(raw_weights is PackedVector4Array, "_CatmullSplinesWeights present (PackedVector4Array)")
	var weights_a := raw_weights as PackedVector4Array
	# Analytic layout for the straight +Z cylinder: the x/y gather rows are
	# exact zeros (every control point has x = y = 0), the z rows carry the
	# geometry, row 3 is zero (Unity's Vector3 -> Vector4 w=0 parity), and only
	# the 3 baked segments are filled (rows at s*4+r; padding stays zero). The
	# catmull gate proves the packing math; this pins the feeder's slot layout.
	var slot0_weights_ok := weights_a.size() == 128
	for s in 3:
		if weights_a[s * 4 + 2] == Vector4.ZERO:
			slot0_weights_ok = false
		if weights_a[s * 4] != Vector4.ZERO or weights_a[s * 4 + 1] != Vector4.ZERO:
			slot0_weights_ok = false
	for i in range(12, 32):
		if weights_a[i] != Vector4.ZERO:
			slot0_weights_ok = false
	_check(slot0_weights_ok,
		"slot 0 weight rows: 3 baked segments, z-rows non-zero, x/y rows + padding zero (straight-axis analytic)")
	_check(weights_a.size() == 128 and weights_a[3] == Vector4.ZERO,
		"slot 0 weight matrix row 3 zeroed (Unity Vector3->Vector4 w=0 parity)")
	_check(weights_a.size() == 128 and weights_a[64] == Vector4.ZERO, "slot 2 weight block stays zeroed")

	var arcs := dup_a.get_shader_parameter("_CatmullSplinesArcLength") as PackedFloat32Array
	_check(arcs.size() == 4 and arcs[0] > 0.0, "_CatmullSplinesArcLength sized 4, slot 0 > 0")
	var dlut := dup_a.get_shader_parameter("_CatmullSplinesDistanceLUT") as PackedFloat32Array
	_check(dlut.size() == 128 and dlut[31] > 0.0, "_CatmullSplinesDistanceLUT sized 128, slot 0 last sample > 0")
	var blut := dup_a.get_shader_parameter("_CatmullSplinesBinormalLUT") as PackedVector3Array
	_check(blut.size() == 64 and blut[0].distance_to(Vector3(-1, 0, 0)) < EPS,
		"_CatmullSplinesBinormalLUT sized 64, slot 0 frame == (-1,0,0)")

	var raw_blend: Variant = dup_a.get_shader_parameter("_PenetratorDataBlend")
	_check(raw_blend is PackedFloat32Array, "_PenetratorDataBlend present (PackedFloat32Array)")
	var blend_a := raw_blend as PackedFloat32Array
	_check(blend_a.size() == 4 and blend_a[0] == 1.0,
		"_PenetratorDataBlend slot 0 == 1 (direct distance 0.5 <= dick length 2.0)")
	_check(blend_a.size() == 4 and blend_a[1] == 0.0 and blend_a[2] == 0.0 and blend_a[3] == 0.0,
		"unused blend slots zeroed")

	var wd := dup_a.get_shader_parameter("_PenetratorDataWorldDistance") as PackedFloat32Array
	_check(wd.size() == 4 and absf(wd[0] - 0.5) < EPS, "_PenetratorDataWorldDistance[0] == direct_world_distance (0.5)")
	var wl := dup_a.get_shader_parameter("_PenetratorDataWorldDickLength") as PackedFloat32Array
	_check(wl.size() == 4 and absf(wl[0] - 2.0) < EPS, "_PenetratorDataWorldDickLength[0] == direct_world_dick_length (2.0)")
	var gs := dup_a.get_shader_parameter("_PenetratorDataGirthScaleFactor") as PackedFloat32Array
	_check(gs.size() == 4 and absf(gs[0] - 1.0) < EPS, "_PenetratorDataGirthScaleFactor[0] == direct_girth_scale_factor (1.0)")
	var ang := dup_a.get_shader_parameter("_PenetratorDataAngle") as PackedFloat32Array
	_check(ang.size() == 4 and absf(ang[0]) < EPS, "_PenetratorDataAngle[0] == direct_angle (0.0)")

	var ir := dup_a.get_shader_parameter("_PenetratorDataInitialRight") as PackedVector3Array
	_check(ir.size() == 4 and ir[0].distance_to(Vector3(-1, 0, 0)) < EPS,
		"_PenetratorDataInitialRight[0] == curve binormal at t=0 (-1,0,0)")
	var iu := dup_a.get_shader_parameter("_PenetratorDataInitialUp") as PackedVector3Array
	_check(iu.size() == 4 and iu[0].distance_to(Vector3(0, -1, 0)) < EPS,
		"_PenetratorDataInitialUp[0] == cross(forward, right).normalized (0,-1,0)")
	var hole := dup_a.get_shader_parameter("_PenetratorDataHoleSubCurveCount") as PackedInt32Array
	_check(hole.size() == 4 and hole[0] == 3, "_PenetratorDataHoleSubCurveCount[0] == 3 (parity/dead data)")

	var raw_counts_b: Variant = dup_b.get_shader_parameter("_CatmullSplinesPointCount")
	_check(raw_counts_b is PackedInt32Array and (raw_counts_b as PackedInt32Array)[0] == 4,
		"target B's own material instance received slot 0 data too (no crosstalk needed)")

	print("== (f) girth maps: defensive while GirthData has no map ==")
	_check(dup_a.get_shader_parameter("_DickGirthMapX") == null,
		"_DickGirthMapX skipped when no GirthData is wired")
	# Built through ResourceLoader + can_instantiate so this gate stays loadable
	# and green even while the parallel GirthData port is mid-edit (the
	# feeder's girth_datas slot is Object-typed for the same reason).
	var girth_script := ResourceLoader.load("res://addons/com.naelstrof.penetrationtech/GirthData.gd")
	if girth_script != null and girth_script.can_instantiate():
		feeder.girth_datas = [girth_script.new()]
		feeder.apply_deformation()
	_check(dup_a.get_shader_parameter("_DickGirthMapX") == null,
		"GirthData stub returning null binds nothing and does not crash")

	print("== (g) penetration_notify path (Penetrable stub signal) ==")
	var penetrable := Penetrable.new()
	penetrable.name = "Hole"
	rig.add_child(penetrable)
	feeder.penetrable_targets = [NodePath("../Hole")]
	feeder.apply_deformation()
	var stub_penetrator := Penetrator.new()
	stub_penetrator.name = "Dick"
	rig.add_child(stub_penetrator)
	# Emits penetration_notify -> NotifyPenetration stores (slot 0, distance 0.4)
	# and rebinds immediately, like Unity's property-block swap.
	penetrable.set_penetration_depth(stub_penetrator, 0.4, Callable())
	var wd_after := dup_a.get_shader_parameter("_PenetratorDataWorldDistance") as PackedFloat32Array
	_check(wd_after.size() == 4 and absf(wd_after[0] - 0.4) < EPS,
		"NotifyPenetration stored world distance 0.4 and rebound the material")
	var blend_after := dup_a.get_shader_parameter("_PenetratorDataBlend") as PackedFloat32Array
	_check(blend_after.size() == 4 and blend_after[0] == 1.0,
		"blend stays 1.0 through the stub penetrator (0.4 <= get_world_length() 1.0)")

	print("== (h) penetrator NodePath slot accepts the stub ==")
	feeder.penetrator_path = NodePath("../Dick")
	feeder.penetrable_targets = []
	feeder.apply_deformation()
	var blend_stub := dup_a.get_shader_parameter("_PenetratorDataBlend") as PackedFloat32Array
	var wd_stub := dup_a.get_shader_parameter("_PenetratorDataWorldDistance") as PackedFloat32Array
	_check(blend_stub.size() == 4 and blend_stub[0] == 1.0,
		"stub Penetrator via penetrator_path: get_world_length() 1.0 >= notify distance 0.4 -> blend 1")
	_check(wd_stub.size() == 4 and absf(wd_stub[0] - 0.4) < EPS,
		"notify distance persists while the stub lacks its own distance source")

	print("== (i) direct_curve_points fallback (authored points, no code curve) ==")
	var feeder2 := ProceduralDeformation.new()
	feeder2.name = "Feeder2"
	feeder2.render_targets = [NodePath("../TargetA")]
	feeder2.direct_curve_points = [PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 2, 0), Vector3(0, 4, 0)])]
	rig.add_child(feeder2)
	# Two feeders on one target = last writer wins (the documented
	# one-feeder-per-target contract); presence of the points-baked pack is all
	# this proves.
	feeder2.apply_deformation()
	var counts2 := dup_a.get_shader_parameter("_CatmullSplinesPointCount") as PackedInt32Array
	_check(counts2.size() == 4 and counts2[0] == 3,
		"direct_curve_points bakes + packs (point count 3: 2 segments + 1)")
