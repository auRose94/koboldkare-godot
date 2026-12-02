extends Resource
class_name RendererSubMeshMask

var renderer: Node
var mask: int = ~0

func _init() -> void:
    mask = ~0

func should_draw_submesh(index: int) -> bool:
    return RendererSubMeshMask.get_mask(mask, index)

static func set_mask(m: int, index: int, set: bool) -> int:
    if set:
        return m | (1 << index)
    else:
        return m & ~(1 << index)

static func toggle_mask(m: int, index: int) -> int:
    return set_mask(m, index, !get_mask(m, index))

static func get_mask(m: int, index: int) -> bool:
    return (m & (1 << index)) != 0