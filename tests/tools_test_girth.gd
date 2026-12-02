extends SceneTree
# Gate for the native GirthData port (KodotKareExtension/src/girth_data.cpp)
# and the GDScript girth/detail texture pipeline (GirthData.gd).
# Run:
#   godot --headless --path /home/rose/Work/kodot-kare/KodotKare --script res://tests/tools_test_girth.gd
#
# (SceneTree gate in the tools_test_catmull.gd style; the old Node variant was
# driven through res://tests/tools_test_girth.tscn, which this supersedes.)
#
# The test mesh is a cylinder along +Z: length 2.0 (z in [-1, 1]), radius 0.25,
# with dick root at (0,0,-1) and forward +Z. The C# pipeline on this mesh has
# exact analytic answers: maxLocalLength 2.0, maxLocalGirthRadius 0.25, girth
# curve 0.25 along the shaft, offset curves 0, detail 128 interior / 127 last
# column.

var failures := 0

func check(label: String, got: float, want: float, tol: float) -> void:
	if absf(got - want) > tol:
		print("FAIL  %s: got %f want %f (tol %f)" % [label, got, want, tol])
		failures += 1
	else:
		print("PASS  %s: %f" % [label, got])

func checkf(cond: bool, label: String) -> void:
	if cond:
		print("PASS  %s" % label)
	else:
		print("FAIL  %s" % label)
		failures += 1

func _process(_delta: float) -> bool:
	if not ClassDB.class_exists("KodotKareGirthData"):
		print("NATIVE TEST SKIPPED - extension not loaded")
		quit(1)
		return true
	var gd := GirthData.new()
	check("extension present -> world_length differs from stub", 0.0 if gd.get_world_length() == 1.0 and not gd._native else 1.0, 1.0, 0.001)

	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var segments := 24
	var rings := 8
	for r in range(rings + 1):
		var z := -1.0 + 2.0 * float(r) / float(rings)
		for s in range(segments):
			var a := TAU * float(s) / float(segments)
			vertices.append(Vector3(0.25 * cos(a), 0.25 * sin(a), z))
	for r in range(rings):
		for s in range(segments):
			var s1 := (s + 1) % segments
			var a := r * segments + s
			var b := r * segments + s1
			var c := (r + 1) * segments + s
			var d := (r + 1) * segments + s1
			indices.append_array(PackedInt32Array([a, c, b, b, c, d]))

	var ok := gd.compute_from_arrays(vertices, indices,
		Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(1, 0, 0))
	if not ok:
		print("FAIL  compute returned error")
		failures += 1

	check("max_local_length", gd._native.get_max_local_length(), 2.0, 0.0001)
	check("max_local_girth_radius", gd._native.get_max_local_girth_radius(), 0.25, 0.0001)
	check("girth at 0.5", gd.get_world_girth_radius(0.5), 0.25, 0.01)
	check("girth at 1.5", gd.get_world_girth_radius(1.5), 0.25, 0.01)
	var off: Vector3 = gd.get_scaled_spline_space_offset(1.0)
	check("offset x ~ 0 (centered cylinder)", off.x, 0.0, 0.01)
	check("offset y ~ 0 (centered cylinder)", off.y, 0.0, 0.01)

	var detail: PackedByteArray = gd._native.get_detail_map()

	# Diagnostics: the raw unwrap map should be fully covered for a cylinder.
	var raw: PackedByteArray = gd._native.get_base_frame().get_raw_map()
	var empty_cols := {}
	for i in range(64):
		var filled := 0
		for j in range(64):
			if raw[i + j * 64] > 0:
				filled += 1
		if filled < 64:
			empty_cols[i] = filled
	if empty_cols.is_empty():
		print("PASS  raw map fully covered")
	else:
		var sample := []
		for k in empty_cols.keys():
			sample.append("%d:%d" % [k, empty_cols[k]])
		print("DIAG  raw map columns not fully filled (col:filled): ", sample.slice(0, 12), " total=", empty_cols.size())
	var col_dump := PackedStringArray()
	for j in range(64):
		col_dump.append(str(int(raw[0 + j * 64]) / 32))
	print("DIAG  col0 values/32 by row: ", "".join(col_dump))
	if detail.size() != 64 * 64:
		print("FAIL  detail map size ", detail.size())
		failures += 1
	else:
		var bad := 0
		for i in range(63):
			for j in range(64):
				if absi(int(detail[i + j * 64]) - 128) > 2:
					bad += 1
		check("detail interior ~128 (bad px: %d)" % bad, 0.0 if bad == 0 else 1.0, 0.0, 0.5)
		var last_ok := true
		for j in range(64):
			if int(detail[63 + j * 64]) != 127:
				last_ok = false
		check("detail last column == 127 (C# special case)", 1.0 if last_ok else 0.0, 1.0, 0.001)

	# --- girth/detail TEXTURE pipeline (P0 gap #2, GirthData.gd) ---
	var girth_tex: ImageTexture = gd.get_girth_map()
	var girth_img: Image = gd._girth_map_image
	if girth_tex == null or girth_img == null:
		print("FAIL  girth map not built (tex=%s img=%s)" % [girth_tex != null, girth_img != null])
		failures += 1
	else:
		checkf(girth_tex is ImageTexture, "girth map is ImageTexture")
		check("girth map width", girth_tex.get_width(), 64.0, 0.001)
		check("girth map height", girth_tex.get_height(), 64.0, 0.001)
		checkf(girth_img.get_format() == Image.FORMAT_R8, "girth map format R8")
		# 64x64 builds 7 levels including the base; get_mipmap_count() counts
		# the 6 below the base level. The shader samples with explicit LOD, so
		# the chain must exist in the data blob too.
		checkf(girth_img.has_mipmaps() and girth_img.get_mipmap_count() == 6,
			"girth map mip chain has 7 levels incl base (get_mipmap_count=%d)" % girth_img.get_mipmap_count())
		check("girth map mip data size", girth_img.get_data().size(), 5461.0, 0.001)
		# Cylinder: radius == max girth everywhere -> every texel saturates.
		check("girth map center ~ 1.0 (cylinder)", girth_img.get_pixel(32, 32).r, 1.0, 0.05)
		var gdata := girth_img.get_data()
		check("girth map top mip ~ 255", float(gdata[gdata.size() - 1]), 255.0, 1.0)
		# Monotonic along the distance axis within every angle row. Direction
		# is taken per row; the flat cylinder rows stay constant (weak case).
		var mono_ok := true
		var mono_row := -1
		for j in range(64):
			var dir := 0
			var prev := int(roundf(girth_img.get_pixel(0, j).r * 255.0))
			for i in range(1, 64):
				var cur := int(roundf(girth_img.get_pixel(i, j).r * 255.0))
				var step := cur - prev
				if absi(step) > 2:
					var s := signi(step)
					if dir == 0:
						dir = s
					elif s != dir:
						mono_ok = false
						mono_row = j
				prev = cur
		if mono_ok:
			print("PASS  girth map values monotonic per row")
		else:
			print("FAIL  girth map values monotonic per row (first bad row %d)" % mono_row)
			failures += 1
		check("girth map getter caches", 1.0 if gd.get_girth_map() == girth_tex else 0.0, 1.0, 0.001)

	var detail_tex: ImageTexture = gd.get_detail_map()
	var detail_img: Image = gd._detail_map_image
	if detail_tex == null or detail_img == null:
		print("FAIL  detail map not built (tex=%s img=%s)" % [detail_tex != null, detail_img != null])
		failures += 1
	else:
		check("detail map width", detail_tex.get_width(), 128.0, 0.001)
		check("detail map height", detail_tex.get_height(), 64.0, 0.001)
		checkf(detail_img.get_format() == Image.FORMAT_R8, "detail map format R8")
		checkf(detail_img.has_mipmaps() and detail_img.get_mipmap_count() == 7,
			"detail map mip chain has 8 levels incl base (get_mipmap_count=%d)" % detail_img.get_mipmap_count())
		var dbad := 0
		for i in range(127):
			for j in range(64):
				var b := int(roundf(detail_img.get_pixel(i, j).r * 255.0))
				if absi(b - 128) > 2:
					dbad += 1
		check("detail interior ~128 at 128 wide (bad px: %d)" % dbad, 0.0 if dbad == 0 else 1.0, 0.0, 0.5)
		var dlast_ok := true
		for j in range(64):
			if int(roundf(detail_img.get_pixel(127, j).r * 255.0)) != 127:
				dlast_ok = false
		check("detail last column == 127 (C# special case)", 1.0 if dlast_ok else 0.0, 1.0, 0.001)
		var ddata := detail_img.get_data()
		check("detail map top mip ~ 128", float(ddata[ddata.size() - 1]), 128.0, 2.0)
		check("detail map getter caches", 1.0 if gd.get_detail_map() == detail_tex else 0.0, 1.0, 0.001)

	gd.release()
	checkf(gd.get_girth_map() == null and gd.get_detail_map() == null, "release() drops the texture caches")
	if failures > 0:
		print("GIRTH TEST FAILED (", failures, " failures)")
		quit(1)
	else:
		print("GIRTH TEST PASS")
		quit(0)
	return true
