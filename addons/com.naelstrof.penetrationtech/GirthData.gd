## Ported Unity->Godot GirthData facade.
## The real math lives in the KodotKareNative GDExtension
## (KodotKareExtension/src/girth_data.cpp, port of GirthData.cs). When the
## extension is present this delegates to KodotKareGirthData; without it the
## old stub values keep every caller compiling and running.
##
## GIRTH/DETAIL TEXTURE PIPELINE (P0 gap #2; port of GirthData.cs
## GenerateFrame's RenderTexture bookkeeping + GetGirthMap/GetDetailMap):
##
##   get_girth_map():
##     Unity's GetGirthMap hands out the 64x64 R8 RenderTexture the dick mesh
##     was unwrapped into (u = distance along the dick / its length, v =
##     angle around it / 2pi, value = radial distance / maxLocalGirthRadius)
##     with mips generated manually (useMipMap = true, autoGenerateMips =
##     false, explicit GenerateMips()). Here the same raster comes from the
##     native software unwrap (GirthFrame.get_raw_map()) and the mip chain is
##     built with Image.generate_mipmaps(): 64x64 yields 7 levels including
##     the base level (Image.get_mipmap_count() reports the 6 below base).
##     MIPMAPS ARE LOAD-BEARING: penetration_deform.gdshaderinc samples this
##     map with an explicit LOD (textureLod(girthMap, uv,
##     diffDistance*smoothness*smoothness)); a mipless texture would blur the
##     deformation with distance incorrectly.
##
##   get_detail_map():
##     Port of GirthFrame.PopulateDetailMap (ring distance to the offset
##     curve, minus the girth curve, scaled by max girth and centered on
##     0.5; last column forced to 127). Built at 128-wide distance resolution
##     per the KodotKare port spec. NOTE: Unity's decompile actually
##     allocates a 64x64 detail map, so 128-wide is a deliberate, documented
##     deviation: the native 64-wide raw raster is linearly resampled along u
##     (even columns hit native columns exactly, odd columns take midpoints)
##     and the offset/girth curves are re-evaluated at the finer steps.
##
##   FORMAT: Godot 4 has a native Image.FORMAT_R8, so Unity's R8/linear setup
##   ports 1:1 (no L8/RGB8 fallback needed). Byte layout matches the native
##   raster directly (x = distance, y = angle; no swizzle).
##
##   WRAP MODES: Unity sets wrapU = Clamp, wrapV = Repeat. Godot's Texture2D
##   has no per-axis wrap flags - that limitation is real. The consumer
##   shader already reproduces clamp-U on its own: it samples
##   fract(girthSampleUV) and zeroes the sample when girthSampleUV.x >= 1.0
##   or <= 0.0, so a repeated U fetch can never contribute a wrapped value.
##   Repeat on V matches Unity's wrapV = Repeat (and fract() covers it
##   explicitly too). Feeds should declare the sampler uniforms with explicit
##   hints in the consumer shader so the mips actually filter, e.g.:
##     uniform sampler2D _DickGirthMapX : filter_linear_mipmap, repeat_enable;
##   (Godot's plain sampler2D default also repeats, matching wrapV, but the
##   explicit hints keep the mip filtering intentional.)

class_name GirthData
extends RefCounted

const GIRTH_MAP_SIZE := 64
const DETAIL_MAP_WIDTH := 128
## C# PopulateDetailMap forces the last column to 127 so the wrapped seam
## sample sits just below the 0.5 midpoint (pulls the seam inward, never out).
const DETAIL_MAP_SEAM_BYTE := 127

var world_length: float = 1.0

var _native: Resource = null

## Cached texture pipeline outputs; rebuilt lazily after each compute.
var _girth_map: ImageTexture = null
var _girth_map_image: Image = null
var _detail_map: ImageTexture = null
var _detail_map_image: Image = null

func _init(renderer: Node = null, root_bone: Node = null, forward: Vector3 = Vector3.FORWARD, up: Vector3 = Vector3.UP, right: Vector3 = Vector3.RIGHT) -> void:
	if ClassDB.class_exists("KodotKareGirthData"):
		_native = ClassDB.instantiate("KodotKareGirthData")
		if _native != null and renderer != null:
			_compute_from_renderer(renderer, root_bone, forward, up, right)

## Feed the dick mesh (in renderer-local space) through the native pipeline.
func compute_from_arrays(vertices: PackedVector3Array, indices: PackedInt32Array,
		root: Vector3, forward: Vector3, up: Vector3, right: Vector3) -> bool:
	if _native == null:
		return false
	_native.set_dick_frame(root, forward, up, right)
	# Explicit bool: _native is a Resource, so the compute() result is Variant
	# and `:=` inference is a parse error (which hangs --script runs).
	var ok: bool = _native.compute(vertices, indices) == OK
	if ok:
		_invalidate_maps()
	return ok

func _compute_from_renderer(renderer: Node, root_bone: Node, forward: Vector3, up: Vector3, right: Vector3) -> void:
	var mesh_instance := renderer as MeshInstance3D
	if mesh_instance == null or mesh_instance.mesh == null:
		return
	var mesh: Mesh = mesh_instance.mesh
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		if arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var base := vertices.size()
		vertices.append_array(arrays[Mesh.ARRAY_VERTEX])
		var surface_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if surface_indices.is_empty():
			for v in range(arrays[Mesh.ARRAY_VERTEX].size()):
				indices.append(base + v)
		else:
			for idx in surface_indices:
				indices.append(base + idx)
	# Local-space frame; the C# skinned bindpose bookkeeping stays TODO until
	# the port carries skinned dick meshes (see girth_data.h).
	var root_pos: Vector3 = root_bone.position if root_bone is Node3D else Vector3.ZERO
	compute_from_arrays(vertices, indices, root_pos, forward, up, right)

func get_world_length() -> float:
	if _native != null:
		return _native.get_world_length(Transform3D(Basis(), Vector3.ZERO), 1.0)
	return world_length

func get_world_girth_radius(world_distance_along_dick: float) -> float:
	if _native != null:
		return _native.get_world_girth_radius(world_distance_along_dick, Transform3D(Basis(), Vector3.ZERO), 1.0)
	return 0.5

func get_knot_force(world_distance_along_dick: float) -> float:
	return 0.0

func get_scaled_spline_space_offset(world_distance_along_dick: float) -> Vector3:
	if _native != null:
		var off: Vector2 = _native.get_local_offset(world_distance_along_dick)
		return Vector3(off.x, off.y, 0.0)
	return Vector3.ZERO

## Mipmapped 64x64 R8 unwrap (layout contract in the class header). Returns
## null without the extension.
func get_girth_map() -> ImageTexture:
	if _native == null:
		return null
	if _girth_map == null:
		_build_maps()
	return _girth_map

## Mipmapped 128x64 R8 detail map (layout contract in the class header).
## Returns null without the extension.
func get_detail_map() -> ImageTexture:
	if _native == null:
		return null
	if _detail_map == null:
		_build_maps()
	return _detail_map

## Builds both texture images from the native base frame. Shares one raw
## raster fetch; safe to call repeatedly (callers cache the ImageTextures).
func _build_maps() -> void:
	# GirthFrame is a native RefCounted (not Resource), so the static type here
	# must be RefCounted or the assignment is rejected at runtime.
	var frame: RefCounted = _native.get_base_frame()
	if frame == null:
		return
	var raw: PackedByteArray = frame.get_raw_map()
	var max_length: float = _native.get_max_local_length()
	var max_girth: float = _native.get_max_local_girth_radius()
	if raw.size() != GIRTH_MAP_SIZE * GIRTH_MAP_SIZE or max_length <= 0.0 or max_girth <= 0.0:
		return
	# --- girth map: the raw unwrap as-is, plus the manual mip chain ---
	var girth_img := Image.create_from_data(GIRTH_MAP_SIZE, GIRTH_MAP_SIZE, false, Image.FORMAT_R8, raw)
	girth_img.generate_mipmaps()
	_girth_map_image = girth_img
	_girth_map = ImageTexture.create_from_image(girth_img)
	# --- detail map: PopulateDetailMap math at 128-wide distance steps ---
	var bytes := PackedByteArray()
	bytes.resize(DETAIL_MAP_WIDTH * GIRTH_MAP_SIZE)
	for i in range(DETAIL_MAP_WIDTH):
		# Even i land exactly on native raster columns, odd i take midpoints.
		var u: float = float(i) * float(GIRTH_MAP_SIZE) / float(DETAIL_MAP_WIDTH)
		var c0 := mini(int(u), GIRTH_MAP_SIZE - 1)
		var c1 := mini(c0 + 1, GIRTH_MAP_SIZE - 1)
		var frac: float = u - float(c0)
		var time: float = float(i) / float(DETAIL_MAP_WIDTH) * max_length
		var offset: Vector2 = frame.evaluate_offset(time)
		var girth: float = frame.evaluate_girth(time)
		for j in range(GIRTH_MAP_SIZE):
			if i == DETAIL_MAP_WIDTH - 1:
				bytes[i + j * DETAIL_MAP_WIDTH] = DETAIL_MAP_SEAM_BYTE
				continue
			var angle: float = float(j) / float(GIRTH_MAP_SIZE) * TAU
			var ring_radius: float = (
				(float(raw[c0 + j * GIRTH_MAP_SIZE]) * (1.0 - frac)
					+ float(raw[c1 + j * GIRTH_MAP_SIZE]) * frac) / 255.0
			) * max_girth
			# Same ring mapping as the native PopulateDetailMap port:
			# (sin(a - PI/2), cos(a - PI/2)) * radius.
			var ring := Vector2(sin(angle - PI * 0.5) * ring_radius, cos(angle - PI * 0.5) * ring_radius)
			var d: float = (ring.distance_to(offset) - girth) / max_girth
			bytes[i + j * DETAIL_MAP_WIDTH] = int(roundf(clampf(d + 0.5, 0.0, 1.0) * 255.0))
	var detail_img := Image.create_from_data(DETAIL_MAP_WIDTH, GIRTH_MAP_SIZE, false, Image.FORMAT_R8, bytes)
	detail_img.generate_mipmaps()
	_detail_map_image = detail_img
	_detail_map = ImageTexture.create_from_image(detail_img)

func _invalidate_maps() -> void:
	_girth_map = null
	_girth_map_image = null
	_detail_map = null
	_detail_map_image = null

func get_girth_scale_factor() -> float:
	if _native != null:
		return _native.get_max_local_girth_radius()
	return 1.0

func release() -> void:
	_native = null
	_invalidate_maps()
