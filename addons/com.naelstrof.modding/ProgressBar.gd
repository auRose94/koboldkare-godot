extends Control
## KoboldProgressBar
## A simple UI progress bar that resizes a child control based on a value.
## The outline defines the full size, and the progress bar is resized proportionally.
## Named KoboldProgressBar to avoid shadowing Godot's native ProgressBar control.

class_name KoboldProgressBar

@export var outline: Control
@export var progress_bar: Control

func _ready() -> void:
	set_progress(0.0)

func set_progress(progress: float) -> void:
	if outline == null or progress_bar == null:
		return
	var outline_size: Vector2 = outline.size
	var clamped_progress: float = clampf(progress, 0.0, 1.0)
	progress_bar.size = Vector2(outline_size.x * clamped_progress, outline_size.y)