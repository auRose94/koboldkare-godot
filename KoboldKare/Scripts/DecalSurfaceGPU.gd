class_name DecalSurfaceGPU
extends Node
## GPU, Unity-faithful per-mesh runtime decal surface.
##
## Mirrors SkinnedMeshDecals.PaintDecal: a per-surface persistent RenderTexture
## (never cleared) is painted by drawing the ACTUAL mesh through an orthographic
## decal-projector. The projector shader flattens the mesh into its UV2 plane so
## each fragment lands at the texel matching its UV2, then writes a stamp where
## the fragment's real world position falls inside a stamp box oriented by the
## hit normal (milk/paint) — or clears (water erase).
##
## The viewport texture is assigned to the source material's `decal` slot and
## sampled on UV2 by the decalable shader. The main mesh is untouched.
##
## Usage:
##   var ds = DecalSurfaceGPU.new()
##   ds.setup(mesh_instance, source_material)   # mesh must have UV2
##   add_child(ds)
##   ds.paint_stamp(world_pos, normal, stamp_tex, radius)
##   ds.erase_stamp(world_pos, normal, radius)

@export var resolution := 1024
@export var projector_shader: Shader

var viewport: SubViewport
var _material: ShaderMaterial
var _erase_material: ShaderMaterial
var _active_material: ShaderMaterial
var _mesh_instance: MeshInstance3D
var _target_material: Material
var _target_material_rid: RID
var _orig_material: Material
var _command_queue: Array[Dictionary] = []
var _draining_queue := false

func setup(source_mesh: MeshInstance3D, target_material: Material) -> void:
	if source_mesh == null or source_mesh.mesh == null:
		push_error("DecalSurfaceGPU: source mesh is missing")
		return
	_target_material = target_material
	_material = ShaderMaterial.new()
	_material.shader = projector_shader if projector_shader else load("res://KoboldKare/Shaders/decal_projector.gdshader")
	_erase_material = ShaderMaterial.new()
	_erase_material.shader = load("res://KoboldKare/Shaders/decal_erase_projector.gdshader")
	var surface_format: int = int(source_mesh.mesh.surface_get_format(0))
	var use_uv0_fallback: bool = (surface_format & Mesh.ARRAY_FORMAT_TEX_UV2) == 0
	_material.set_shader_parameter("use_uv0_fallback", use_uv0_fallback)
	_erase_material.set_shader_parameter("use_uv0_fallback", use_uv0_fallback)
	# duplicate the mesh for the projector pass (shares the ArrayMesh; cheap)
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.mesh = source_mesh.mesh
	_mesh_instance.material_override = _material
	_mesh_instance.transform = Transform3D.IDENTITY  # flattened into UV2 plane
	source_mesh.set_meta("decal_surface_gpu", self)
	source_mesh.add_to_group("decal_surfaces")
	_material.set_shader_parameter("source_model", source_mesh.global_transform)
	_erase_material.set_shader_parameter("source_model", source_mesh.global_transform)
	# Clear once while bringing the projector online, then re-arm one GPU draw
	# per paint/erase so the target accumulates like Unity's RenderTexture.
	viewport = SubViewport.new()
	viewport.size = Vector2i(resolution, resolution)
	viewport.set_update_mode(SubViewport.UPDATE_DISABLED)
	viewport.set_clear_mode(SubViewport.CLEAR_MODE_NEVER)
	viewport.set_use_own_world_3d(true)
	viewport.transparent_bg = true
	add_child(viewport)
	var cam := Camera3D.new()
	cam.current = true
	cam.cull_mask = 1
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.0
	cam.look_at_from_position(Vector3(0.5, 0.5, 1.0), Vector3(0.5, 0.5, 0.0), Vector3(0, 1, 0))
	viewport.add_child(cam)
	_mesh_instance.layers = 1
	viewport.add_child(_mesh_instance)
	# bind the live viewport texture to the target material's `decal` slot
	if _target_material is ShaderMaterial:
		_target_material.set_shader_parameter("decal", viewport.get_texture())
		_target_material.set_shader_parameter("decal_use_uv0", use_uv0_fallback)
	elif _target_material is StandardMaterial3D:
		_target_material.albedo_texture = viewport.get_texture()

func _drain_queue() -> void:
	if _draining_queue or viewport == null:
		return
	_draining_queue = true
	while not _command_queue.is_empty():
		var command: Dictionary = _command_queue.pop_front()
		var material: ShaderMaterial = command["material"]
		material.set_shader_parameter("stamp_position", command["position"])
		material.set_shader_parameter("stamp_normal", command["normal"])
		material.set_shader_parameter("stamp_size", command["size"])
		material.set_shader_parameter("stamp_depth", command["depth"])
		if not command["erase"]:
			material.set_shader_parameter("stamp", command["stamp"])
			material.set_shader_parameter("stamp_color", command["tint"])
		_mesh_instance.material_override = material
		viewport.set_update_mode(SubViewport.UPDATE_ALWAYS)
		await get_tree().process_frame
		await get_tree().process_frame
		viewport.set_update_mode(SubViewport.UPDATE_DISABLED)
	_draining_queue = false

func _get_material() -> ShaderMaterial:
	return _material

func paint_stamp(world_pos: Vector3, normal: Vector3, stamp: Texture2D, radius: float,
		depth: float = 0.5, tint: Color = Color.WHITE) -> void:
	_command_queue.append({"material": _material, "position": world_pos,
			"normal": normal, "size": Vector2(radius, radius), "depth": depth,
			"stamp": stamp, "tint": tint, "erase": false})
	_drain_queue()

func erase_stamp(world_pos: Vector3, normal: Vector3, radius: float, depth: float = 0.5) -> void:
	_command_queue.append({"material": _erase_material, "position": world_pos,
			"normal": normal, "size": Vector2(radius, radius), "depth": depth,
			"stamp": null, "tint": Color.WHITE, "erase": true})
	_drain_queue()

func get_texture() -> Texture2D:
	return viewport.get_texture()
