extends Node3D

## DecalLifetime - Godot 4 port of Unity's DecalLifetime script.
## Destroys the node after a set lifetime.

@export var lifetime: float = 60.0
var die_time: float

func _ready() -> void:
	die_time = Time.get_ticks_msec() / 1000.0 + lifetime

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() / 1000.0 > die_time:
		queue_free()
