extends RefCounted
class_name PenetrationTechTools

const LAYER_NAME := "Penetrables"

static func get_penetrable_layer() -> int:
    for i in range(32):
        var layer_name = ProjectSettings.get_setting("layer_names/3d_physics/layer_" + str(i), "")
        if layer_name == LAYER_NAME:
            return i
    push_warning("Penetrables layer not found. Set it in 'Project Settings > Layer Names > 3D Physics'.")
    return 3

static func get_penetrable_mask() -> int:
    return 1 << get_penetrable_layer()