class_name HoleTBaker
extends RefCounted

## Editor-side holeT baker: the GDScript port of PenetrationTech's
## ProceduralDeformationEditor "Bake All..." button (Unity source
## KoboldKare/Packages/com.naelstrof.penetrationtech/Scripts/ProceduralDeformation.cs,
## lines ~15-101). For every vertex of every surface it finds each penetrable
## spline's closest time from the vertex position and writes one holeT per
## penetrator slot into the mesh's UV2 -- the per-mesh data that makes the
## penetrable half of kobold.gdshader's deformation actually work (the vertex
## stage feeds UV2 into GetDeformationFromPenetrators_float as uv2, one holeT
## per curve slot).
##
## UV2 PACKING (the one real divergence from Unity's data layout)
##   Unity bakes TEXCOORD2 as a float4: one holeT per penetrator, 4 slots per
##   mesh (slot o -> uvs[i][o]). Godot's UV2 (ARRAY_TEX_UV2) is a plain vec2,
##   so only TWO penetrator slots fit per mesh:
##     UV2.x = slot 0 holeT   (curve slot 0, _DickGirthMapX)
##     UV2.y = slot 1 holeT   (curve slot 1, _DickGirthMapY)
##   Slots 2 and 3 cannot be stored in Godot's UV2. This is honest, not lazy:
##   kobold.gdshader already packs vec4(UV2, 0.0, 0.0) into the shaderinc's
##   uv2 param, so curve slots 2/3 always read holeT = 0 in the Godot consumer
##   no matter what the bake would like to write. Spline slots past index 1
##   passed to bake_uv2() are ignored with a warning (use bake_report() to
##   surface this in tooling). Full 4-slot parity would need a second custom
##   attribute channel (ARRAY_CUSTOM0..3) plus a shader change.
##
## SPACE ASSUMPTION
##   Unity transforms each vertex into world space (localToWorldMatrix) before
##   querying the world-space Penetrable curves. This baker does NO transform:
##   mesh vertices and CatmullSpline control points are assumed to already
##   live in the SAME space (mesh-local). The caller is responsible for that
##   alignment -- e.g. bake from an ArrayMesh whose vertices were moved into
##   spline space, or express the spline points in mesh space.
##
## SMOOTHING (bake-side, distinct from the shader's runtime smoothness)
##   Unity queries each spline with GetClosestTimeFromPosition(worldPosition,
##   256): a single uniform grid over t = i/256, i in 0..255, so baked holeT
##   always snaps to that grid. smoothing = 1.0 (default) is exactly that.
##   Each additional whole +1.0 adds one refinement pass that resamples 256
##   points inside a +-1/256 window around the best t, shrinking the window
##   each pass (sub-grid precision, useful for high-poly meshes whose holeT
##   stair-steps on the coarse grid). Fractional parts are ignored. The result
##   is clamped back into Unity's reachable domain [0, 1 - 1/samples] so baked
##   holeT never reaches 1.0 (the penetration_deform.gdshaderinc binormal LUT
##   reads out of bounds at t = 1.0; see that file's TODO).
##
## DOUBLE-BAKE GUARD (Unity parity)
##   Unity's bake names each output "X(Clone)" (UnityEngine.Object.Instantiate
##   appends "(Clone)") and refuses to bake a mesh whose name already contains
##   "Clone" -- baking baked data would stack bakespace on bakespace. Same
##   guard here, on resource_name: bake_uv2() returns null with a pushed error
##   instead of throwing.
##
## DEVIATIONS FROM UNITY
##   - No progress bar / folder picker: this is a pure headless function; the
##     future ProceduralDeformation editor port wraps it with UI.
##   - No .asset write / sharedMesh swap: returns the NEW ArrayMesh; callers
##     save ResourceSaver-style and swap themselves (returns null on guard
##     failures where Unity throws).
##   - Godot 4.7 API: surface data comes from the Mesh base class
##     (surface_get_arrays / surface_get_blend_shape_arrays / materials);
##     LODs have no public getter in this build, and surface compression
##     flags are not carried over (surface_get_arrays decompresses), so the
##     returned mesh is uncompressed. Normals, tangents, colors, UVs, skin
##     (bones/weights), blend shapes, surface names, materials and the shadow
##     mesh ARE preserved. Input mesh is never mutated.
##   - Only the non-Fast GetClosestTimeFromPosition is used (Unity's bake uses
##     it too); get_closest_time_from_position_fast would be faster but
##     per-segment coarse.

## Godot UV2 is a vec2: only two penetrator slots fit per mesh (Unity packs 4
## into TEXCOORD2.xyzw). Slots past this index are ignored by bake_uv2().
const UV2_SLOT_COUNT := 2

## Unity's bake samples GetClosestTimeFromPosition with 256 samples.
const UNITY_BAKE_SAMPLES := 256

## Refinement passes cap for smoothing (smoothing = passes, 1 = Unity parity).
const MAX_SMOOTHING_PASSES := 8

## bake_report() default: a vertex whose closest point on a spline is farther
## than this many units is counted as "no close point" (world units, caller's
## space). Unity has no equivalent -- this is a port-side diagnostic.
const DEFAULT_FAR_THRESHOLD := 1.0

## Unity's Instantiate appends "(Clone)" to the baked mesh's name; the
## double-bake guard rejects names containing it.
const CLONE_MARKER := "Clone"


## Port of ProceduralDeformationEditor's per-mesh bake: writes holeT per
## penetrator slot into UV2 of a NEW ArrayMesh (input unmutated). splines is
## an Array of CatmullSpline; splines[0] -> UV2.x, splines[1] -> UV2.y,
## splines[2..] ignored (Godot UV2 only has 2 components; see class docs).
## Returns null (with a pushed error) on the double-bake guard or a null /
## non-CatmullSpline entry, mirroring Unity's exceptions.
static func bake_uv2(mesh: ArrayMesh, splines: Array, smoothing: float = 1.0, samples: int = UNITY_BAKE_SAMPLES) -> ArrayMesh:
	if mesh == null:
		push_error("HoleTBaker.bake_uv2: mesh is null.")
		return null
	if mesh.resource_name.contains(CLONE_MARKER):
		push_error("HoleTBaker.bake_uv2: mesh \"%s\" looks like an already baked mesh (Unity \"Clone\" guard). Reset your mesh if you want to bake from original data." % mesh.resource_name)
		return null
	var active_splines := _validated_splines(splines)
	if active_splines.is_empty() and not splines.is_empty():
		# _validated_splines already pushed the specific error.
		return null
	if active_splines.size() > UV2_SLOT_COUNT:
		push_warning("HoleTBaker.bake_uv2: %d splines given but Godot UV2 is a vec2 -- baking slots 0..1 only (Unity packs 4 into TEXCOORD2.xyzw). Slots 2..%d ignored." % [active_splines.size(), active_splines.size() - 1])
	# smoothing = number of passes: 1 == Unity's single 256-sample grid pass.
	var passes := clampi(int(smoothing), 1, MAX_SMOOTHING_PASSES)
	samples = maxi(samples, 1)

	var baked := ArrayMesh.new()
	baked.resource_name = "%s(Clone)" % mesh.resource_name
	for b in mesh.get_blend_shape_count():
		baked.add_blend_shape(mesh.get_blend_shape_name(b))

	for s in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		if arrays.is_empty():
			continue
		var verts_value = arrays[Mesh.ARRAY_VERTEX]
		var verts: PackedVector3Array = verts_value if verts_value != null else PackedVector3Array()
		# Unity pads missing UVs with Vector4.zero; Godot's resize zero-fills.
		var uv2_value = arrays[Mesh.ARRAY_TEX_UV2]
		var uv2: PackedVector2Array = uv2_value if uv2_value != null else PackedVector2Array()
		if uv2.size() < verts.size():
			uv2.resize(verts.size())
		if not verts.is_empty() and not active_splines.is_empty():
			for i in verts.size():
				var t0 := _closest_t(active_splines[0], verts[i], passes, samples)
				var t1 := 0.0
				if active_splines.size() > 1:
					t1 = _closest_t(active_splines[1], verts[i], passes, samples)
				uv2[i] = Vector2(t0, t1)
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		# Custom channel format bits live in the surface format; everything
		# else is auto-detected from the arrays themselves.
		var format := mesh.surface_get_format(s)
		var blend_arrays: Array = mesh.surface_get_blend_shape_arrays(s)
		baked.add_surface_from_arrays(mesh.surface_get_primitive_type(s), arrays, blend_arrays, {}, format & Mesh.ARRAY_FORMAT_CUSTOM_MASK)
		var surface_name := mesh.surface_get_name(s)
		if not surface_name.is_empty():
			baked.surface_set_name(s, surface_name)
		var material := mesh.surface_get_material(s)
		if material != null:
			baked.surface_set_material(s, material)
	if mesh.get_shadow_mesh() != null:
		baked.shadow_mesh = mesh.get_shadow_mesh()
	return baked


## Diagnostics for tooling (the Unity editor has no equivalent). Reports
## per-surface and total vertex counts, and per slot (only the slots that fit
## UV2): the baked holeT range, the distance from each vertex to its closest
## curve point, and how many vertices have no close point (distance >
## far_threshold). Uses Unity's plain 256-sample grid (no smoothing passes) --
## report numbers are what smoothing = 1.0 would bake.
static func bake_report(mesh: ArrayMesh, splines: Array, far_threshold: float = DEFAULT_FAR_THRESHOLD) -> Dictionary:
	var report := {
		"surface_count": 0,
		"vertex_count": 0,
		"vertex_counts": PackedInt32Array(),
		"bakeable_slot_count": UV2_SLOT_COUNT,
		"slot_count": 0,
		"ignored_spline_count": 0,
		"null_spline_count": 0,
		"far_threshold": far_threshold,
		"samples": UNITY_BAKE_SAMPLES,
		"per_slot": [],
		"clone_guard_tripped": false,
	}
	if mesh == null:
		report["error"] = "mesh is null"
		return report
	if mesh.resource_name.contains(CLONE_MARKER):
		report["clone_guard_tripped"] = true
	var active_splines: Array = []
	for spline in splines:
		if spline is CatmullSpline:
			active_splines.append(spline)
		else:
			report["null_spline_count"] += 1
	report["surface_count"] = mesh.get_surface_count()
	report["slot_count"] = mini(active_splines.size(), UV2_SLOT_COUNT)
	report["ignored_spline_count"] = active_splines.size() - report["slot_count"]

	var per_surface_counts := PackedInt32Array()
	for s in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var verts_value = arrays[Mesh.ARRAY_VERTEX] if not arrays.is_empty() else null
		var verts: PackedVector3Array = verts_value if verts_value != null else PackedVector3Array()
		per_surface_counts.append(verts.size())
	report["vertex_counts"] = per_surface_counts
	report["vertex_count"] = 0
	for count in per_surface_counts:
		report["vertex_count"] += count

	for slot in report["slot_count"]:
		var spline: CatmullSpline = active_splines[slot]
		var slot_report := {
			"index": slot,
			"t_min": INF,
			"t_max": -INF,
			"distance_min": INF,
			"distance_max": 0.0,
			"far_vertex_count": 0,
			"far_max_distance": 0.0,
		}
		for s in mesh.get_surface_count():
			var arrays: Array = mesh.surface_get_arrays(s)
			if arrays.is_empty():
				continue
			var verts_value = arrays[Mesh.ARRAY_VERTEX]
			if verts_value == null:
				continue
			var verts: PackedVector3Array = verts_value
			for i in verts.size():
				var t := spline.get_closest_time_from_position(verts[i], UNITY_BAKE_SAMPLES)
				var distance := spline.get_position_from_t(t).distance_to(verts[i])
				slot_report["t_min"] = minf(slot_report["t_min"], t)
				slot_report["t_max"] = maxf(slot_report["t_max"], t)
				slot_report["distance_min"] = minf(slot_report["distance_min"], distance)
				slot_report["distance_max"] = maxf(slot_report["distance_max"], distance)
				if distance > far_threshold:
					slot_report["far_vertex_count"] += 1
					slot_report["far_max_distance"] = maxf(slot_report["far_max_distance"], distance)
		if slot_report["t_min"] == INF:
			# No vertices anywhere (empty mesh): normalize the sentinels.
			slot_report["t_min"] = 0.0
			slot_report["t_max"] = 0.0
			slot_report["distance_min"] = 0.0
		report["per_slot"].append(slot_report)
	return report


# -- Internals -----------------------------------------------------------------

## Shared validation for bake_uv2: returns the splines that will be baked, in
## order. If ANY entry is null or not a CatmullSpline (Unity throws "Please
## make sure the Penetrables array doesn't have any nulls..."), pushes the
## specific error and returns an empty Array so the caller can bail.
static func _validated_splines(splines: Array) -> Array:
	var out: Array = []
	for spline in splines:
		if spline is CatmullSpline:
			out.append(spline)
		else:
			# str() (not get_class()): entries may be builtins/null with no get_class().
			push_error("HoleTBaker: splines array must only contain CatmullSpline instances (found %s). Please make sure the splines array doesn't have any nulls..." % str(spline))
			return []
	return out


## Unity's bake: one uniform grid pass at i/samples (never probes t = 1 --
## faithful CatmullSpline quirk), then `passes - 1` refinement passes that
## resample the grid inside a +-window around the best t. The final value is
## clamped to Unity's reachable domain [(samples-1)/samples] so baked holeT
## stays below the shaderinc's broken t = 1.0 path.
static func _closest_t(spline: CatmullSpline, position: Vector3, passes: int, samples: int) -> float:
	var best_t := spline.get_closest_time_from_position(position, samples)
	var window := 1.0 / float(samples)
	for _pass in maxi(passes - 1, 0):
		if samples < 2:
			break
		var lo := maxf(best_t - window, 0.0)
		var hi := minf(best_t + window, 1.0)
		var best_distance := INF
		for i in samples:
			var t := lo + (hi - lo) * float(i) / float(samples - 1)
			var distance := spline.get_position_from_t(t).distance_to(position)
			if distance < best_distance:
				best_distance = distance
				best_t = t
		window = (hi - lo) / float(samples - 1)
	return minf(best_t, float(samples - 1) / float(samples))
