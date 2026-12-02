@tool
extends Camera3D
# DebugCameraRay - Ported from Unity's DebugCameraRay.cs
# Draws a grid of debug lines from the camera through the viewport.

var _mesh_instance: MeshInstance3D

func _ready() -> void:
	# Create a MeshInstance3D child to hold the debug lines
	_mesh_instance = MeshInstance3D.new()
	add_child(_mesh_instance)
	_mesh_instance.name = "DebugRayMesh"
	_update_lines()

func _process(_delta: float) -> void:
	_update_lines()

func _update_lines() -> void:
	if not is_inside_tree():
		return

	var proj: Projection = Projection()
	var inv_proj: Projection = proj.inverse()
	var cam_to_world: Transform3D = global_transform

	# Create an ImmediateMesh for lines
	var mesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)

	# Grid of UV coordinates (0 to 0.9 step 0.1)
	for x in range(0.0, 1.0, 0.1):
		for y in range(0.0, 1.0, 0.1):
			var uv = Vector2(x, y)
			# Convert UV to NDC (range -1 to 1)
			var ndc = Vector3(uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0, 0.0)
			# Unproject to view space (w=1)
			var view_vec = inv_proj * Vector4(ndc.x, ndc.y, ndc.z, 1.0)
			# Transform direction to world space (w=0)
			var dir = cam_to_world.basis * Vector3(view_vec.x, view_vec.y, view_vec.z)
			# Draw line from camera position along the direction
			var from = global_position
			var to = from + dir
			mesh.surface_add_vertex(from)
			mesh.surface_add_vertex(to)

	mesh.surface_end()

	# Assign the mesh and set a red material
	_mesh_instance.mesh = mesh
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color.RED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh_instance.material_override = mat
