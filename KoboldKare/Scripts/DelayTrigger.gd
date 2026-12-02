extends Node3D
## DelayTrigger: emits a signal after a random delay.

signal triggered

@export var wait_time: float = 1.0
@export var wait_variance: float = 1.0

var _timer: float = 0.0
var _actual_wait_time: float

func _ready():
	_actual_wait_time = wait_time + randf_range(-wait_variance, wait_variance)
	_actual_wait_time = max(_actual_wait_time, 0.0)

func _process(delta):
	_timer += delta
	if _timer >= _actual_wait_time:
		triggered.emit()
		queue_free()
