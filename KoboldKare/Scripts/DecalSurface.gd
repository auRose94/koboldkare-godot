class_name DecalSurface
extends Node
## Per-mesh runtime decal texture (the `_DecalColorMap` analogue). Holds an
## ImageTexture sampled by the decalable shader on UV2; stamps (milk drips,
## paint) are blended into it, and erase stamps (water cleaning) clear it.
##
## The stamp is placed at a UV2-space position: a raycast hit gives the
## triangle + barycentric coords on the mesh, which interpolates the UV2 of the
## hit point; the stamp sprite is blended into the texture there. This mirrors
## SkinnedMeshDecals.PaintDecal without needing a GPU command-buffer path.

@export var resolution := 1024
@export var clear_color := Color(0, 0, 0, 0)

var _img := Image.create_empty(resolution, resolution, false, Image.FORMAT_RGBA8)

func _ready():
	_img.fill(clear_color)

func get_texture() -> ImageTexture:
	var t := ImageTexture.create_from_image(_img)
	return t

func paint_stamp(stamp: Image, center: Vector2, radius: float, opacity: float = 1.0) -> void:
	"""Blend a stamp sprite into the decal texture at a UV2-space position."""
	if stamp.is_empty():
		return
	var r := maxi(1, int(radius))
	var x0 := clampi(int(center.x * resolution) - r, 0, resolution - 1)
	var y0 := clampi(int(center.y * resolution) - r, 0, resolution - 1)
	var x1 := clampi(int(center.x * resolution) + r, 0, resolution - 1)
	var y1 := clampi(int(center.y * resolution) + r, 0, resolution - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var su := float(x - x0) / float(x1 - x0) if x1 > x0 else 0.5
			var sv := float(y - y0) / float(y1 - y0) if y1 > y0 else 0.5
			var sc := stamp.get_pixel(clampi(int(su * (stamp.get_width() - 1)), 0, stamp.get_width() - 1),
					clampi(int(sv * (stamp.get_height() - 1)), 0, stamp.get_height() - 1))
			var dst := _img.get_pixel(x, y)
			var a := sc.a * opacity
			_img.set_pixel(x, y, Color(
				lerpf(dst.r, sc.r, a),
				lerpf(dst.g, sc.g, a),
				lerpf(dst.b, sc.b, a),
				maxf(dst.a, a)))

func erase_stamp(center: Vector2, radius: float, strength: float = 1.0) -> void:
	"""Erase (water cleaning): clear the decal texture in a radius."""
	var r := maxi(1, int(radius))
	var x0 := clampi(int(center.x * resolution) - r, 0, resolution - 1)
	var y0 := clampi(int(center.y * resolution) - r, 0, resolution - 1)
	var x1 := clampi(int(center.x * resolution) + r, 0, resolution - 1)
	var y1 := clampi(int(center.y * resolution) + r, 0, resolution - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := Vector2(x, y).distance_to(Vector2(center.x * resolution, center.y * resolution))
			if d <= radius:
				var dst := _img.get_pixel(x, y)
				_img.set_pixel(x, y, Color(dst.r, dst.g, dst.b, maxf(0.0, dst.a * (1.0 - strength))))

func get_uv2_from_world(hit_world_pos: Vector3, mesh_instance: MeshInstance3D, shape_idx: int = 0) -> Vector2:
	"""Convert world hit position to UV2 coordinates for the mesh instance.
	Uses PhysicsServer shape index to find mesh surface and interpolate UV2.
	Returns Vector2(0.5, 0.5) if lookup fails."""
	if mesh_instance == null:
		return Vector2(0.5, 0.5)
	var mesh = mesh_instance.get_mesh()
	if mesh == null or not mesh is ArrayMesh:
		return Vector2(0.5, 0.5)
	
	# Convert world to local
	var world_to_local = mesh_instance.global_transform.affine_inverse()
	var local_pos = world_to_local * hit_world_pos
	
	# Get surface index from shape index (simplified mapping)
	# In practice, shape index maps to collision shape which maps to mesh surface
	# For now, assume shape_idx == surface_idx or use first surface
	var surface_idx = shape_idx
	var surface_count = mesh.get_surface_count()
	if surface_idx >= surface_count:
		surface_idx = 0
	
	# Get vertex and UV2 arrays
	var arrays = mesh.surface_get_arrays(surface_idx)
	if arrays.size() < 3:
		return Vector2(0.5, 0.5)
	
	var vertices = arrays[Mesh.ARRAY_VERTEX]
	var uv2 = arrays[Mesh.ARRAY_TEX_UV2]
	if uv2.is_empty():
		return Vector2(0.5, 0.5)
	
	# Find closest triangle (brute force for now)
	var min_dist = INF
	var best_uv = Vector2(0.5, 0.5)
	var indices = arrays[Mesh.ARRAY_INDEX]
	var has_indices = indices.size() > 0
	
	if has_indices:
		for i in range(0, indices.size(), 3):
			var i0 = indices[i]
			var i1 = indices[i + 1]
			var i2 = indices[i + 2]
			var v0 = vertices[i0]
			var v1 = vertices[i1]
			var v2 = vertices[i2]
			
			# Barycentric coordinates
			var v0v1 = v1 - v0
			var v0v2 = v2 - v0
			var v0p = local_pos - v0
			var d00 = v0v1.dot(v0v1)
			var d01 = v0v1.dot(v0v2)
			var d11 = v0v2.dot(v0v2)
			var d20 = v0p.dot(v0v1)
			var d21 = v0p.dot(v0v2)
			var denom = d00 * d11 - d01 * d01
			if abs(denom) < 1e-6:
				continue
			var v = (d11 * d20 - d01 * d21) / denom
			var w = (d00 * d21 - d01 * d20) / denom
			var u = 1.0 - v - w
			
			if u >= 0 and v >= 0 and w >= 0:
				var dist = local_pos.distance_squared_to(v0 + v0v1 * v + v0v2 * w)
				if dist < min_dist:
					min_dist = dist
					var uv0 = uv2[i0]
					var uv1 = uv2[i1]
					var uv2v = uv2[i2]
					best_uv = uv0 * u + uv1 * v + uv2v * w
	else:
		# Non-indexed mesh
		for i in range(0, vertices.size(), 3):
			var v0 = vertices[i]
			var v1 = vertices[i + 1]
			var v2 = vertices[i + 2]
			var v0v1 = v1 - v0
			var v0v2 = v2 - v0
			var v0p = local_pos - v0
			var d00 = v0v1.dot(v0v1)
			var d01 = v0v1.dot(v0v2)
			var d11 = v0v2.dot(v0v2)
			var d20 = v0p.dot(v0v1)
			var d21 = v0p.dot(v0v2)
			var denom = d00 * d11 - d01 * d01
			if abs(denom) < 1e-6:
				continue
			var v = (d11 * d20 - d01 * d21) / denom
			var w = (d00 * d21 - d01 * d20) / denom
			var u = 1.0 - v - w
			
			if u >= 0 and v >= 0 and w >= 0:
				var dist = local_pos.distance_squared_to(v0 + v0v1 * v + v0v2 * w)
				if dist < min_dist:
					min_dist = dist
					var uv0 = uv2[i]
					var uv1 = uv2[i + 1]
					var uv2v = uv2[i + 2]
					best_uv = uv0 * u + uv1 * v + uv2v * w
	
	return best_uv

func get_pixel(uv2: Vector2) -> Color:
	"""Read the decal color at a UV2 position (for verification/tests)."""
	return _img.get_pixel(clampi(int(uv2.x * resolution), 0, resolution - 1),
			clampi(int(uv2.y * resolution), 0, resolution - 1))