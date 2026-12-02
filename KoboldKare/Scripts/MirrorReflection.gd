extends Node3D
## MirrorReflection.gd
## Godot 4 port of Unity's MirrorReflection.cs
## Creates a real-time reflection using a SubViewport and a mirrored Camera3D.
## Attach this script to a Node3D that has a MeshInstance3D child with a material
## that uses a shader with a uniform named "reflection_texture" (or similar).
## The reflection will be updated every frame.

@export var texture_size: int = 256
@export var clip_plane_offset: float = 0.07
@export var reflect_layers: int = 0xFFFFFFFF  # default all layers
@export var disable_pixel_lights: bool = true  # kept for compatibility, not used in Godot

var _reflection_viewport: SubViewport
var _reflection_camera: Camera3D
var _reflection_texture: ViewportTexture
var _material: Material
var _mesh_instance: MeshInstance3D

func _ready():
    # Find the MeshInstance3D child
    _mesh_instance = get_node_or_null("MeshInstance3D")
    if _mesh_instance == null:
        # Try to find any MeshInstance3D in children
        for child in get_children():
            if child is MeshInstance3D:
                _mesh_instance = child
                break
    if _mesh_instance == null:
        push_warning("MirrorReflection: No MeshInstance3D found. Reflection will not work.")
        return

    # Get the material from the mesh (first surface)
    var mesh = _mesh_instance.mesh
    if mesh == null:
        push_warning("MirrorReflection: MeshInstance3D has no mesh.")
        return
    _material = mesh.surface_get_material(0)
    if _material == null:
        # Try to get a material override
        _material = _mesh_instance.material_override
    if _material == null:
        push_warning("MirrorReflection: No material found. Reflection will not work.")
        return

    # Create the SubViewport
    _reflection_viewport = SubViewport.new()
    _reflection_viewport.name = "ReflectionViewport"
    _reflection_viewport.size = Vector2i(texture_size, texture_size)
    _reflection_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    _reflection_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
    _reflection_viewport.msaa_3d = Viewport.MSAA_2X  # optional
    add_child(_reflection_viewport)

    # Create the reflection camera
    _reflection_camera = Camera3D.new()
    _reflection_camera.name = "ReflectionCamera"
    _reflection_camera.current = false
    _reflection_camera.cull_mask = reflect_layers
    _reflection_viewport.add_child(_reflection_camera)

    # Get the viewport texture
    _reflection_texture = _reflection_viewport.get_texture()

    # Apply the texture to the material if it has a shader parameter
    if _material is ShaderMaterial:
        _material.set_shader_parameter("reflection_texture", _reflection_texture)
    else:
        # For StandardMaterial3D, we could set the albedo texture, but that's not a reflection.
        # We'll just warn.
        push_warning("MirrorReflection: Material is not a ShaderMaterial. Reflection texture not applied.")

func _process(_delta):
    if _reflection_camera == null or _mesh_instance == null:
        return

    # Get the main camera
    var main_cam = get_viewport().get_camera_3d()
    if main_cam == null:
        return

    # Compute the reflection plane in world space
    var plane_point = global_position
    var plane_normal = global_transform.basis.y.normalized()

    # Reflect the camera position across the plane
    var cam_pos = main_cam.global_position
    var dist = cam_pos.dot(plane_normal) - plane_point.dot(plane_normal)
    var reflected_pos = cam_pos - 2.0 * dist * plane_normal

    # Reflect the camera basis (orientation)
    # We reflect each basis vector across the plane
    var cam_basis = main_cam.global_transform.basis
    var reflected_basis = Basis()
    for i in range(3):
        var vec = cam_basis[i]
        reflected_basis[i] = vec - 2.0 * vec.dot(plane_normal) * plane_normal

    # Set the reflection camera transform
    _reflection_camera.global_transform = Transform3D(reflected_basis, reflected_pos)

    # Set the projection to match the main camera
    _reflection_camera.fov = main_cam.fov
    _reflection_camera.near = main_cam.near
    _reflection_camera.far = main_cam.far
    _reflection_camera.keep_aspect = main_cam.keep_aspect
    _reflection_camera.size = main_cam.size  # for orthographic

    # Optionally adjust the clip plane to avoid seeing through the mirror
    # This is a simplified version; full oblique clipping is more complex.
    # We'll just set the camera position to be slightly offset to avoid z-fighting.
    _reflection_camera.global_position = reflected_pos + plane_normal * clip_plane_offset

func _exit_tree():
    # Clean up
    if _reflection_viewport != null:
        _reflection_viewport.queue_free()
    _reflection_viewport = null
    _reflection_camera = null
    _reflection_texture = null