extends Node

signal key_down
signal key_up

@export var key: String = ""

func _process(delta):
    if key.is_empty():
        return
    if Input.is_action_just_pressed(key):
        key_down.emit()
    if Input.is_action_just_released(key):
        key_up.emit()
