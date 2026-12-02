extends Node
# BlendShapeCopier.gd
# Converts from Unity's BlendShapeCopier MonoBehaviour.
# Copies blend shape weights from a source MeshInstance3D to a target MeshInstance3D
# based on matching blend shape names.

@export var from_renderer: MeshInstance3D
@export var to_renderer: MeshInstance3D

var blend_shape_pairs: Array[Vector2i] = []

func _ready() -> void:
    if from_renderer == null or to_renderer == null:
        push_error("BlendShapeCopier: from_renderer and to_renderer must be assigned.")
        return
    var from_mesh: Mesh = from_renderer.mesh
    var to_mesh: Mesh = to_renderer.mesh
    if from_mesh == null or to_mesh == null:
        push_error("BlendShapeCopier: Both MeshInstance3D nodes must have meshes assigned.")
        return
    var from_count: int = from_mesh.get_blend_shape_count()
    var to_count: int = to_mesh.get_blend_shape_count()
    for x in range(from_count):
        var from_name: String = from_mesh.get_blend_shape_name(x)
        for y in range(to_count):
            if from_name == to_mesh.get_blend_shape_name(y):
                blend_shape_pairs.append(Vector2i(x, y))
                break

func _process(_delta: float) -> void:
    if blend_shape_pairs.is_empty():
        return
    for pair in blend_shape_pairs:
        var weight: float = from_renderer.get_blend_shape_weight(pair.x)
        to_renderer.set_blend_shape_weight(pair.y, weight)