extends Node3D

@export var kobold: Node3D
@export var small_transform: Node3D
@export var big_transform: Node3D
@export var own_transform: Node3D

var last_size: float = -999.0
var initial_position: Vector3
var initial_rotation: Vector3
var initial_scale: Vector3

func _ready():
    if own_transform:
        initial_position = own_transform.position
        initial_rotation = own_transform.rotation
        initial_scale = own_transform.scale
    else:
        initial_position = position
        initial_rotation = rotation
        initial_scale = scale

func _process(delta):
    if not kobold:
        return
    var new_size: float = kobold.get_genes().breast_size
    if new_size != last_size:
        var t: float
        if new_size < 20.0:
            t = new_size / 20.0
            if small_transform and own_transform:
                own_transform.position = small_transform.position.lerp(initial_position, t)
                own_transform.rotation = small_transform.rotation.slerp(initial_rotation, clamp(t, 0.0, 1.0))
                own_transform.scale = small_transform.scale.lerp(initial_scale, t)
        else:
            t = (new_size - 20.0) / 20.0
            if big_transform and own_transform:
                own_transform.position = initial_position.lerp(big_transform.position, t)
                own_transform.rotation = initial_rotation.slerp(big_transform.rotation, clamp(t, 0.0, 1.0))
                own_transform.scale = initial_scale.lerp(big_transform.scale, t)
        last_size = new_size