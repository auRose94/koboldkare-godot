class_name MeshTessellator
extends RefCounted

## CPU mesh tessellation for the Godot 4 port.
##
## Godot 4 has no hull/domain shader stages and no geometry shaders, so the
## Unity (URP/Amplify) tessellation boilerplate the ported shaders carry can
## never execute on the GPU (and never did in Unity either: TESSELLATION_ON is
## undefined there). This utility reproduces the two useful cases on the CPU:
##   1. statically raising mesh density (silhouette / normal shading quality
##      for closeups), and
##   2. baking a displacement function into the mesh ("displaced tess"
##      precomputed at import/bake time).
##
## Everything here is pure: no global state, the input mesh is never mutated,
## and results are returned as new ArrayMesh instances. See
## KoboldKare/Scripts/Tessellation/README.md for usage and known limits.
##
## Limits (by design, documented honestly):
##   - Skinned (bones/weights) and blend-shape meshes are refused: the input
##     is returned unchanged with a push_warning. Blend-shape deltas would
##     each need their own subdivision pass; out of scope for now.
##   - Only triangle-list surfaces are subdivided; other primitive types are
##     copied through verbatim with a warning.
##   - Surface LODs, custom channels (CUSTOM0-3) and compression are dropped:
##     stale LODs would be wrong after subdivision, and custom channels have
##     no generic interpolation rule. The engine re-adds its own format-version
##     bits when the new surface is committed.
##   - Normals/tangents are interpolated (like GPU tessellation does), so hard
##     creases soften slightly at subdivided edges. Recomputing normals after
##     large displacement is the caller's job (or a future addition).

## Dedup key quantization: attribute values are rounded to 1e-5 buckets when
## building vertex keys. Subdivision computes shared midpoints from identical
## endpoint values, so keys are exact in practice; rounding only guards float
## noise. Distinct vertices closer than ~1e-5 can (incorrectly) merge, which
## is acceptable for game meshes and documented in the README.
const _QUANTUM: float = 100000.0

## Surface format flag bits carried over from an ArrayMesh source. Everything
## else (compression, custom-channel and bone-related bits, empty-vertex,
## engine format-version bits) describes data we do not reproduce, so it is
## dropped. Note: Godot 3's ARRAY_FLAG_USE_2D_UV / USE_2D_UV2 do not exist in
## Godot 4; the closest surviving flag is ARRAY_FLAG_USE_2D_VERTICES.
const _CARRIED_FLAGS: int = Mesh.ARRAY_FLAG_USE_2D_VERTICES | Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE


## Subdivide every triangle surface of `mesh` 1-to-4 from edge midpoints,
## repeated `levels` times (each level multiplies the triangle count by 4 and
## adds one unique vertex per existing edge: verts_out = verts_in + edges_in).
##
## Preserves per-surface: normals (lerped + renormalized), tangents (xyz lerped
## + renormalized, handedness w taken from the first edge endpoint), UV/UV2,
## vertex colors, surface names and the carried format flags above. AABBs are
## recomputed (per surface by the engine inside add_surface_from_arrays, for
## the mesh via custom_aabb).
##
## Returns a new ArrayMesh. levels < 1 returns the geometry unchanged.
static func subdivide(mesh: Mesh, levels: int = 1) -> ArrayMesh:
	return _run(mesh, Callable(), levels)


## Same as subdivide(), but after each subdivision level `displacement` is
## applied to every UNIQUE vertex of that level (once per unique vertex, not
## once per index; the arrays are deduplicated, so the packed vertex arrays
## are exactly the unique vertices):
##
##   displacement.call(vertex: Vector3, normal: Vector3, uv: Vector2) -> Vector3
##
## The returned Vector3 replaces the vertex position. `normal` is the
## interpolated pre-displacement normal; `uv` is Vector2.ZERO when the surface
## has no UVs. levels < 1 leaves the mesh unchanged (displacement is never
## applied).
##
## IMPORTANT: the callable MUST be pure - no side effects, deterministic,
## depending only on its arguments. It may be evaluated once per unique vertex
## in any order. (It is called once per unique vertex per level, so a function
## that accumulates state would bake inconsistent offsets.)
static func subdivide_with_displacement(mesh: Mesh, displacement: Callable, levels: int = 1) -> ArrayMesh:
	return _run(mesh, displacement, levels)


static func _run(mesh: Mesh, displacement: Callable, levels: int) -> ArrayMesh:
	var empty := ArrayMesh.new()
	if mesh == null:
		push_warning("MeshTessellator.subdivide: mesh is null; returning an empty ArrayMesh.")
		return empty
	var source_am := mesh as ArrayMesh
	var source_prim := mesh as PrimitiveMesh
	if source_am == null and source_prim == null:
		# Bare Mesh.new() and unknown subclasses do not implement the surface
		# virtuals (calling them logs engine errors); refuse cleanly.
		push_warning("MeshTessellator.subdivide: '%s' is a %s; only ArrayMesh and PrimitiveMesh inputs are supported, returning an empty ArrayMesh." % [_describe(mesh), mesh.get_class()])
		return empty
	# Blend shapes: every blend shape target would need its own subdivision
	# pass. Refuse gracefully, returning the input mesh.
	if source_am != null and source_am.get_blend_shape_count() > 0:
		push_warning("MeshTessellator.subdivide: '%s' has blend shapes; skinned/blendshape meshes are out of scope, returning the input mesh unchanged." % _describe(mesh))
		return source_am
	if levels < 1:
		# Nothing to subdivide. Return the input when it is already an
		# ArrayMesh, otherwise a verbatim ArrayMesh copy (stable return type).
		return source_am if source_am != null else _copy_verbatim(mesh)
	var out := ArrayMesh.new()
	var mesh_aabb := AABB()
	var have_aabb := false
	for s in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		# Skinning lives in the surface arrays (BONES/WEIGHTS), not the Mesh
		# resource. Refuse those surfaces and return the input untouched.
		if arrays[Mesh.ARRAY_BONES] != null or arrays[Mesh.ARRAY_WEIGHTS] != null:
			push_warning("MeshTessellator.subdivide: surface %d of '%s' is skinned (ARRAY_BONES/ARRAY_WEIGHTS); skinned meshes are out of scope, returning the input mesh unchanged." % [s, _describe(mesh)])
			return source_am if source_am != null else empty
		var primitive := Mesh.PRIMITIVE_TRIANGLES
		var src_format := 0
		var surface_name := ""
		if source_am != null:
			primitive = source_am.surface_get_primitive_type(s)
			src_format = source_am.surface_get_format(s)
			surface_name = source_am.surface_get_name(s)
		if primitive != Mesh.PRIMITIVE_TRIANGLES:
			push_warning("MeshTessellator.subdivide: surface %d of '%s' is not a triangle list (primitive %d); copying it through verbatim, only triangle lists are subdivided." % [s, _describe(mesh), primitive])
			_verbatim_surface(out, arrays, primitive, src_format, surface_name)
			var v_aabb := _bounds(arrays[Mesh.ARRAY_VERTEX])
			mesh_aabb = v_aabb if not have_aabb else mesh_aabb.merge(v_aabb)
			have_aabb = true
			continue
		var new_arrays := arrays
		for _l in levels:
			new_arrays = _subdivide_arrays(new_arrays)
			if displacement.is_valid():
				new_arrays = _apply_displacement(new_arrays, displacement)
		_commit_surface(out, new_arrays, src_format, surface_name)
		var n_aabb := _bounds(new_arrays[Mesh.ARRAY_VERTEX])
		mesh_aabb = n_aabb if not have_aabb else mesh_aabb.merge(n_aabb)
		have_aabb = true
	if have_aabb:
		out.custom_aabb = mesh_aabb
	return out


## One 1-to-4 midpoint subdivision pass over a triangle-list surface arrays
## Array. Produces a deduplicated, index-based vertex set.
static func _subdivide_arrays(arrays: Array) -> Array:
	if arrays[Mesh.ARRAY_VERTEX] == null:
		# Degenerate surface without positions (USES_EMPTY_VERTEX_ARRAY case);
		# nothing sane to subdivide, pass through.
		return arrays
	var src_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var src_idx_v = arrays[Mesh.ARRAY_INDEX]
	var src_norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var src_tang: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var src_uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var src_uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] if arrays[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
	var src_col: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	# Which attributes exist on this surface. Dictionary so the static helpers
	# can read the feature set without long parameter lists.
	var feat := {
		"norms": arrays[Mesh.ARRAY_NORMAL] != null,
		"tang": arrays[Mesh.ARRAY_TANGENT] != null,
		"uv": arrays[Mesh.ARRAY_TEX_UV] != null,
		"uv2": arrays[Mesh.ARRAY_TEX_UV2] != null,
		"col": arrays[Mesh.ARRAY_COLOR] != null,
	}
	# Plain (reference-typed) Arrays so the static helpers can append; packed
	# arrays are value types in GDScript and would not propagate mutations.
	var bufs := {
		"verts": [],
		"norms": [],
		"tang": [],  # Vector4(x, y, z, w) per vertex
		"uv": [],
		"uv2": [],
		"col": [],
	}
	# Intern every source vertex so even a vertex-soup input becomes indexed.
	var seen := {}
	var remap := PackedInt32Array()
	remap.resize(src_verts.size())
	for i in src_verts.size():
		var key := _vertex_key(src_verts[i], src_norms[i] if feat.norms else Vector3.ZERO, _tangent_at(src_tang, i) if feat.tang else Vector4.ZERO, src_uv[i] if feat.uv else Vector2.ZERO, src_uv2[i] if feat.uv2 else Vector2.ZERO, src_col[i] if feat.col else Color(), feat)
		if seen.has(key):
			remap[i] = seen[key]
		else:
			var ni := _append_vertex(bufs, feat, src_verts[i], src_norms[i] if feat.norms else Vector3.ZERO, _tangent_at(src_tang, i) if feat.tang else Vector4.ZERO, src_uv[i] if feat.uv else Vector2.ZERO, src_uv2[i] if feat.uv2 else Vector2.ZERO, src_col[i] if feat.col else Color())
			seen[key] = ni
			remap[i] = ni
	# Source indices (implicit 0..n-1 for non-indexed soup input).
	var src_idx := PackedInt32Array()
	if src_idx_v != null:
		src_idx = src_idx_v
	else:
		src_idx.resize(src_verts.size())
		for i in src_verts.size():
			src_idx[i] = i
	var indices := PackedInt32Array()
	indices.resize(src_idx.size() * 4)
	if src_idx.size() % 3 != 0:
		push_warning("MeshTessellator: surface index count %d is not a multiple of 3; trailing indices ignored." % src_idx.size())
	var seen_edges := {}
	var warned_bad_index := false
	var w := 0
	for t in range(0, src_idx.size() - 2, 3):
		var i0 := src_idx[t]
		var i1 := src_idx[t + 1]
		var i2 := src_idx[t + 2]
		if i0 < 0 or i0 >= src_verts.size() or i1 < 0 or i1 >= src_verts.size() or i2 < 0 or i2 >= src_verts.size():
			if not warned_bad_index:
				push_warning("MeshTessellator: surface has out-of-range triangle indices; skipping affected triangles.")
				warned_bad_index = true
			continue
		var a: int = remap[i0]
		var b: int = remap[i1]
		var c: int = remap[i2]
		var m_ab := _midpoint(seen_edges, bufs, feat, a, b)
		var m_bc := _midpoint(seen_edges, bufs, feat, b, c)
		var m_ca := _midpoint(seen_edges, bufs, feat, c, a)
		# Winding preserved: (a, m_ab, m_ca) (m_ab, b, m_bc) (m_ca, m_bc, c)
		# plus the center triangle (m_ab, m_bc, m_ca).
		indices[w] = a
		indices[w + 1] = m_ab
		indices[w + 2] = m_ca
		indices[w + 3] = m_ab
		indices[w + 4] = b
		indices[w + 5] = m_bc
		indices[w + 6] = m_ca
		indices[w + 7] = m_bc
		indices[w + 8] = c
		indices[w + 9] = m_ab
		indices[w + 10] = m_bc
		indices[w + 11] = m_ca
		w += 12
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = PackedVector3Array(bufs.verts)
	if feat.norms:
		out[Mesh.ARRAY_NORMAL] = PackedVector3Array(bufs.norms)
	if feat.tang:
		var flat := PackedFloat32Array()
		flat.resize(bufs.tang.size() * 4)
		for i in bufs.tang.size():
			var tv: Vector4 = bufs.tang[i]
			flat[i * 4] = tv.x
			flat[i * 4 + 1] = tv.y
			flat[i * 4 + 2] = tv.z
			flat[i * 4 + 3] = tv.w
		out[Mesh.ARRAY_TANGENT] = flat
	if feat.uv:
		out[Mesh.ARRAY_TEX_UV] = PackedVector2Array(bufs.uv)
	if feat.uv2:
		out[Mesh.ARRAY_TEX_UV2] = PackedVector2Array(bufs.uv2)
	if feat.col:
		out[Mesh.ARRAY_COLOR] = PackedColorArray(bufs.col)
	# Trim any tail left by skipped (out-of-range) triangles.
	indices.resize(w)
	out[Mesh.ARRAY_INDEX] = indices
	return out


static func _vertex_key(p: Vector3, n: Vector3, t: Vector4, uv: Vector2, uv2: Vector2, col: Color, feat: Dictionary) -> String:
	var s := "%d,%d,%d" % [_q(p.x), _q(p.y), _q(p.z)]
	if feat.norms:
		s += "|%d,%d,%d" % [_q(n.x), _q(n.y), _q(n.z)]
	if feat.tang:
		# Include xyz and handedness w: mirrored UV pairs can share position,
		# normal and UV while differing in tangent handedness.
		s += "|%d,%d,%d,%d" % [_q(t.x), _q(t.y), _q(t.z), _q(t.w)]
	if feat.uv:
		s += "|%d,%d" % [_q(uv.x), _q(uv.y)]
	if feat.uv2:
		s += "|%d,%d" % [_q(uv2.x), _q(uv2.y)]
	if feat.col:
		s += "|%d,%d,%d,%d" % [_q(col.r), _q(col.g), _q(col.b), _q(col.a)]
	return s


static func _q(v: float) -> int:
	return roundi(v * _QUANTUM)


static func _tangent_at(tang: PackedFloat32Array, i: int) -> Vector4:
	var o := i * 4
	if o + 3 >= tang.size():
		return Vector4.ZERO
	return Vector4(tang[o], tang[o + 1], tang[o + 2], tang[o + 3])


static func _append_vertex(bufs: Dictionary, feat: Dictionary, p: Vector3, n: Vector3, t: Vector4, uv: Vector2, uv2: Vector2, col: Color) -> int:
	var ni: int = bufs.verts.size()
	bufs.verts.append(p)
	if feat.norms:
		bufs.norms.append(n)
	if feat.tang:
		bufs.tang.append(t)
	if feat.uv:
		bufs.uv.append(uv)
	if feat.uv2:
		bufs.uv2.append(uv2)
	if feat.col:
		bufs.col.append(col)
	return ni


## Return the index of the shared midpoint between interned vertices na/nb,
## creating and caching it on first use (per level).
static func _midpoint(seen_edges: Dictionary, bufs: Dictionary, feat: Dictionary, na: int, nb: int) -> int:
	var key := Vector2i(na, nb) if na < nb else Vector2i(nb, na)
	if seen_edges.has(key):
		return seen_edges[key]
	var va: Vector3 = bufs.verts[na]
	var vb: Vector3 = bufs.verts[nb]
	var ni := _append_vertex(bufs, feat, (va + vb) * 0.5, Vector3.ZERO, Vector4.ZERO, Vector2.ZERO, Vector2.ZERO, Color())
	if feat.norms:
		var n: Vector3 = bufs.norms[na]
		var nb_n: Vector3 = bufs.norms[nb]
		var m := (n + nb_n) * 0.5
		bufs.norms[ni] = m.normalized() if m.length_squared() > 1e-12 else n
	if feat.tang:
		var ta: Vector4 = bufs.tang[na]
		var tb: Vector4 = bufs.tang[nb]
		var t3 := Vector3(ta.x, ta.y, ta.z).lerp(Vector3(tb.x, tb.y, tb.z), 0.5)
		if t3.length_squared() > 1e-12:
			t3 = t3.normalized()
		else:
			t3 = Vector3(ta.x, ta.y, ta.z)
		# Handedness: carry the w of the first edge endpoint (they agree in
		# practice; seams with flipped handedness are split by the vertex key).
		bufs.tang[ni] = Vector4(t3.x, t3.y, t3.z, ta.w)
	if feat.uv:
		var uva: Vector2 = bufs.uv[na]
		bufs.uv[ni] = uva.lerp(bufs.uv[nb], 0.5)
	if feat.uv2:
		var u2a: Vector2 = bufs.uv2[na]
		bufs.uv2[ni] = u2a.lerp(bufs.uv2[nb], 0.5)
	if feat.col:
		var ca: Color = bufs.col[na]
		bufs.col[ni] = ca.lerp(bufs.col[nb], 0.5)
	seen_edges[key] = ni
	return ni


## Apply the displacement callable once per unique vertex (the packed arrays
## are deduplicated, so every element is unique). Returns the same arrays
## Array with ARRAY_VERTEX replaced.
static func _apply_displacement(arrays: Array, displacement: Callable) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms := PackedVector3Array()
	if arrays[Mesh.ARRAY_NORMAL] != null:
		norms = arrays[Mesh.ARRAY_NORMAL]
	var uvs := PackedVector2Array()
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		uvs = arrays[Mesh.ARRAY_TEX_UV]
	var warned_bad := false
	for i in verts.size():
		var n := norms[i] if i < norms.size() else Vector3.ZERO
		var uv := uvs[i] if i < uvs.size() else Vector2.ZERO
		var result = displacement.call(verts[i], n, uv)
		if result is Vector3:
			verts[i] = result
		elif not warned_bad:
			push_error("MeshTessellator: displacement callable returned %s instead of Vector3; vertex positions left unchanged." % type_string(typeof(result)))
			warned_bad = true
	arrays[Mesh.ARRAY_VERTEX] = verts
	return arrays


## Add a surface to `out` from subdivided arrays, deriving the surface format
## from what we actually emit plus the carried flags from the source format.
static func _commit_surface(out: ArrayMesh, arrays: Array, src_format: int, surface_name: String) -> void:
	var fmt := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_INDEX | (src_format & _CARRIED_FLAGS)
	if arrays[Mesh.ARRAY_NORMAL] != null:
		fmt |= Mesh.ARRAY_FORMAT_NORMAL
	if arrays[Mesh.ARRAY_TANGENT] != null:
		fmt |= Mesh.ARRAY_FORMAT_TANGENT
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		fmt |= Mesh.ARRAY_FORMAT_TEX_UV
	if arrays[Mesh.ARRAY_TEX_UV2] != null:
		fmt |= Mesh.ARRAY_FORMAT_TEX_UV2
	if arrays[Mesh.ARRAY_COLOR] != null:
		fmt |= Mesh.ARRAY_FORMAT_COLOR
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
	if surface_name != "":
		out.surface_set_name(out.get_surface_count() - 1, surface_name)


## Copy one surface through unchanged (non-triangle primitives / verbatim
## fallback path).
static func _copy_verbatim(mesh: Mesh) -> ArrayMesh:
	var out := ArrayMesh.new()
	var source_am := mesh as ArrayMesh
	for s in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var primitive := Mesh.PRIMITIVE_TRIANGLES
		var src_format := 0
		var surface_name := ""
		if source_am != null:
			primitive = source_am.surface_get_primitive_type(s)
			src_format = source_am.surface_get_format(s)
			surface_name = source_am.surface_get_name(s)
		_verbatim_surface(out, arrays, primitive, src_format, surface_name)
	return out


static func _verbatim_surface(out: ArrayMesh, arrays: Array, primitive: int, src_format: int, surface_name: String) -> void:
	var fmt := Mesh.ARRAY_FORMAT_INDEX | (src_format & _CARRIED_FLAGS)
	if arrays[Mesh.ARRAY_VERTEX] != null:
		fmt |= Mesh.ARRAY_FORMAT_VERTEX
	if arrays[Mesh.ARRAY_NORMAL] != null:
		fmt |= Mesh.ARRAY_FORMAT_NORMAL
	if arrays[Mesh.ARRAY_TANGENT] != null:
		fmt |= Mesh.ARRAY_FORMAT_TANGENT
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		fmt |= Mesh.ARRAY_FORMAT_TEX_UV
	if arrays[Mesh.ARRAY_TEX_UV2] != null:
		fmt |= Mesh.ARRAY_FORMAT_TEX_UV2
	if arrays[Mesh.ARRAY_COLOR] != null:
		fmt |= Mesh.ARRAY_FORMAT_COLOR
	out.add_surface_from_arrays(primitive, arrays, [], {}, fmt)
	if surface_name != "":
		out.surface_set_name(out.get_surface_count() - 1, surface_name)


static func _bounds(verts) -> AABB:
	if verts == null or verts.is_empty():
		return AABB()
	var lo: Vector3 = verts[0]
	var hi: Vector3 = verts[0]
	for v in verts:
		lo = lo.min(v)
		hi = hi.max(v)
	return AABB(lo, hi - lo)


static func _describe(mesh: Mesh) -> String:
	return mesh.resource_name if mesh.resource_name != "" else "<unnamed mesh>"
