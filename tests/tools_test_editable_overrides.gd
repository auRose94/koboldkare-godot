extends SceneTree
## Headless gate: parse + instantiate the staged mainmap and verify that
## editable-instance overrides survived the load. The prefab GLB imports with
## an extra root level, so the pipe's override child lives at
## pipe (8)/pipe_straight_b/default.

func _init() -> void:
	var path := "res://resources/scenes/mainmap.tscn"
	var ps = ResourceLoader.load(path, "PackedScene")
	if ps == null:
		print("GATE FAIL: could not load ", path)
		quit(1)
		return
	print("parse OK")
	var root: Node = ps.instantiate()
	if root == null:
		print("GATE FAIL: instantiate returned null")
		quit(1)
		return
	print("instantiate OK: ", root.name)
	var def: Node = root.get_node_or_null("CityRegion/Shops/Pawnshop/Pipes/pipe_straight_b__8_/pipe_straight_b/default")
	if def == null:
		print("GATE FAIL: override child missing at pipe (8)/pipe_straight_b/default")
		quit(1)
		return
	var t: Transform3D = def.transform
	print("default override transform: origin=", t.origin, " basis.y=", t.basis.y)
	# expected: origin (0,0,1); basis.y = (1,0,0) i.e. Z-rotation, NOT the prefab identity
	var origin_ok: bool = absf(t.origin.z - 1.0) < 0.001 and absf(t.origin.x) < 0.001 and absf(t.origin.y) < 0.001
	var rot_ok: bool = absf(t.basis.y.x - 1.0) < 0.001
	if origin_ok and rot_ok:
		print("GATE PASS: pipe (8) override applied (origin (0,0,1), Z-rotation basis)")
	else:
		print("GATE FAIL: override transform wrong — origin_ok=", origin_ok, " rot_ok=", rot_ok)
	root.free()
	quit(0)
