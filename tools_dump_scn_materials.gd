extends SceneTree
## Headless: load an imported .scn (ArrayMesh) and dump each surface's material.
## Usage: godot --headless --path . -s tools_dump_scn_materials.gd <res://path.scn> <expected-material-name>

var target_path: String = ""
var expected_mat: String = ""

func _init() -> void:
	var args = OS.get_cmdline_user_args()
	if args.size() >= 2:
		target_path = args[0]
		expected_mat = args[1]
	else:
		target_path = "res://.godot/imported/mainmap_Brick_Brick.glb-679e2e3e8d61ec09d21f4ad3f2cbcc88.scn"
		expected_mat = "bricks_gunmetal"
	print("TARGET=", target_path, " EXPECTED=", expected_mat, " ARGS=", args)
	if target_path == "":
		print("NO ARG")
		quit()
		return
	var res = ResourceLoader.load(target_path)
	if res == null:
		print("LOAD FAILED: ", target_path)
		quit()
		return
	print("LOADED: ", res.get_class())
	var mesh: ArrayMesh = null
	if res is ArrayMesh:
		mesh = res
	elif res is PackedScene:
		var inst = res.instantiate()
		for child in inst.get_children():
			var mi = child as MeshInstance3D
			if mi and mi.get_mesh() and mi.get_mesh() is ArrayMesh:
				mesh = mi.get_mesh()
				break
	if mesh == null:
		print("NO ArrayMesh found")
		quit()
		return
	print("=== %s  surfaces=%d ===" % [target_path, mesh.get_surface_count()])
	for i in range(mesh.get_surface_count()):
		var mat = mesh.surface_get_material(i)
		if mat == null:
			print("  surf %d: NULL" % i)
		else:
			var cls = mat.get_class()
			var pth = mat.get_path()
			var albedo = "no-texture"
			if cls == "StandardMaterial3D":
				var at = mat.get("albedo_texture")
				if at != null:
					albedo = at.get_path()
			print("  surf %d: %s  %s  albedo=%s" % [i, cls, pth, albedo])
			if expected_mat != "" and pth.find(expected_mat) >= 0:
				print("  >>> MATCH expected material '%s'" % expected_mat)
	quit()
