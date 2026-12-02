# MeshTessellator (CPU tessellation)

`MeshTessellator.gd` is a dependency-free static utility for tessellation-like
results on the CPU. The gate that keeps it working lives at the project root:
`tools_test_tessellator.gd`.

## Why this exists

Godot 4 has no hull/domain shader stages and no geometry shaders, so GPU
tessellation is not available at all. The ported Unity (URP/Amplify) shaders
carry tessellation boilerplate, but Unity never compiled it either
(`TESSELLATION_ON` is never defined), so nothing in the port depends on GPU
tess. When we need tessellation-like results, we compute them on the CPU and
ship the resulting mesh.

## When to use it

1. Statically raising mesh density - subdividing a mesh once at load or bake
   time improves silhouette and interpolated-normal shading quality for
   closeups, at the cost of more vertices/triangles.
2. Baking vertex-shader displacement - pass the same displacement function a
   shader would apply and bake it into the vertex positions, producing a
   "displaced tess" look with no runtime shader work.

Do not use it per-frame for large meshes; it is a bake/tool-time utility.

## API

```gdscript
MeshTessellator.subdivide(mesh: Mesh, levels: int = 1) -> ArrayMesh
MeshTessellator.subdivide_with_displacement(mesh: Mesh, displacement: Callable, levels: int = 1) -> ArrayMesh
```

- 1-to-4 midpoint triangle subdivision, repeated `levels` times. Each level
  multiplies the triangle count by 4 (triangle counts only depend on the
  source: `tris_out = tris_in * 4^levels`; vertex counts additionally depend
  on edge counts).
- Handles positions, normals (lerped + renormalized), tangents (xyz lerped +
  renormalized, handedness `w` carried from the first edge endpoint),
  UV, UV2, and vertex colors (all lerped, if present on the source surface).
- Output is deduplicated per surface (vertex key: quantized position +
  normal + tangent + UV + UV2 + color), so results are index-based, not
  vertex soup. Including normal/tangent/UV2 in the key keeps hard edges,
  UV seams and tangent-handedness seams split; the spec minimum
  (position + uv + color) alone would weld e.g. flat-shaded cube corners.
- Recomputes AABBs: per surface inside `add_surface_from_arrays`, and the
  mesh-level AABB via `custom_aabb`. Surface count, names and the preservable
  surface format flags (`ARRAY_FLAG_USE_2D_VERTICES`,
  `ARRAY_FLAG_USE_DYNAMIC_UPDATE`) are carried over.
- `subdivide_with_displacement` applies the callable after each level to every
  unique vertex, exactly once per unique vertex:
  `displacement.call(vertex: Vector3, normal: Vector3, uv: Vector2) -> Vector3`.
  The returned Vector3 replaces the position. `uv` is `Vector2.ZERO` for
  surfaces without UVs. The callable MUST be pure (no side effects,
  deterministic): it may be called once per unique vertex per level.
- Pure utility: no global state, the input mesh is never mutated.

## Known limits (honest list)

- Skinned meshes (surface arrays with `ARRAY_BONES`/`ARRAY_WEIGHTS`) and
  blend-shape meshes are refused: the input is returned unchanged with a
  `push_warning`. Blend-shape targets would each need their own subdivision
  pass. Only `ArrayMesh` and `PrimitiveMesh` inputs are supported; bare
  `Mesh.new()` (no surface virtuals) returns an empty ArrayMesh with a
  warning instead of erroring.
- Only triangle-list surfaces are subdivided. Other primitive types are
  copied through verbatim with a warning.
- No adaptive/distance-based subdivision, no GPU displacement, no normal
  recomputation after displacement (for large displacements, recompute
  normals yourself or extend the tool).
- Normals/tangents are interpolated across edges like GPU tessellation does,
  so hard creases soften slightly at subdivided edges.
- Surface LODs, custom channels (`CUSTOM0`-`CUSTOM3`) and compressed surface
  formats are dropped; Godot 3's `USE_2D_UV`/`USE_2D_UV2` flags do not exist
  in Godot 4 (closest survivor is `ARRAY_FLAG_USE_2D_VERTICES`), so format
  preservation is "derive from what we emit + carry the safe flags".
- Vertex colors are stored as 8-bit RGBA by the engine, so interpolated
  colors quantize to 1/255 steps.
- Vertex dedup quantizes keys to 1e-5 buckets; distinct vertices closer than
  that can merge.
- Because normals are part of the vertex key, a displacement callable that
  depends on the normal can displace normal-split copies of the same point
  differently, producing hairline cracks on hard edges.
- GDScript performance: measured ~31 ms to take a 5000-triangle PlaneMesh to
  20000 triangles (1 level) on the dev machine. If large meshes get slow, the
  upgrade path is porting `_subdivide_arrays`/`_midpoint` to C++ inside
  KodotKareExtension (GDExtension) and keeping the same API here as a thin
  wrapper.

## Running the gate

```sh
godot --headless --path /home/rose/Work/kodot-kare/KodotKare --script res://tools_test_tessellator.gd
```

It prints per-check PASS/FAIL lines, one informational `TIMING:` line, and
finishes with `TESSELLATOR TEST PASS` (exit 0) or
`TESSELLATOR TEST FAIL: <reason>` (exit 1). Covered: subdivision counts for
QuadMesh/BoxMesh at levels 0-2, UV interpolation, unit-length normals,
displacement (including proof the input mesh is not mutated), graceful
refusal of empty/skinned/blend-shape meshes, multi-surface name/format/
color/UV2 preservation, and the timing line.
