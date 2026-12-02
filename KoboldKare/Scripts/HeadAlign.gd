extends Node3D

@export var _head: Node3D
@export var _head_target: Node3D
@export var _offset: Vector3

var _length: float

func _ready():
	_length = _offset.length()

func _physics_process(_delta):
	var temp = _offset
	var forward = -_head_target.global_transform.basis.z
	if forward.y > 0:
		temp.y *= -1.0
	
	var dir = _head_target.global_transform.basis * temp
	dir.y = 0.0
	dir = dir.normalized() * _length
	
	var target = _head_target.global_position + dir
	var diff = target - _head.global_position
	diff.y = 0.0
	
	global_position += diff
