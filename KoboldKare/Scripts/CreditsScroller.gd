extends Control

# Converted from Unity's CreditsScroller.cs
# Uses unscaled time for consistent scrolling regardless of pause.

@export var speed: float = 100.0
@export var height: float = 500.0

var start_time: float = 0.0
var start_y: float = 0.0

func _ready() -> void:
	start_time = Time.get_ticks_msec() / 1000.0
	start_y = position.y

func _process(_delta: float) -> void:
	var current_time = Time.get_ticks_msec() / 1000.0
	var current_position = fposmod((current_time - start_time) * speed, height)
	position.y = start_y + current_position
