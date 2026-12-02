extends Node3D

@export var _distance: float = 5.0
@export var _offset: Vector3 = Vector3.ZERO
@export var rotspeed: float = 0.1

var _origin: Vector3

func _ready():
    _origin = position

func _process(_delta):
    var t = Time.get_ticks_msec() / 1000.0
    var new_pos = _origin + Vector3(sin(t * rotspeed), 0, cos(t * rotspeed)) * _distance + _offset
    position = new_pos
    look_at(_origin, Vector3.UP)