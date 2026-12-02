extends Node3D
class_name JiggleRigLODRenderComponent

signal visibility_change(visible: bool)

func _notification(what: int) -> void:
    match what:
        NOTIFICATION_VISIBILITY_CHANGED:
            visibility_change.emit(is_visible_in_tree())
        NOTIFICATION_EXIT_TREE:
            visibility_change.emit(false)