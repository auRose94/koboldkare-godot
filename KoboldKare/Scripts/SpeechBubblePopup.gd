extends Control
## SpeechBubblePopup - Ported from Unity C# to Godot 4 GDScript
## Animates the scale of a UI element using a Curve resource.

@export var bounce_curve: Curve
@export var target_transform: Control

var duration := 0.4
var elapsed := 0.0
var is_animating := false
var desired_scale := Vector2.ONE

func _ready():
	# Determine the target scale from the referenced Control's size.
	if target_transform:
		desired_scale = target_transform.size
	else:
		desired_scale = size  # Fallback to own size

	# Start from a tiny scale (matching Unity's 0.001f).
	scale = Vector2.ONE * 0.001
	elapsed = 0.0
	is_animating = true

func _process(delta):
	if not is_animating:
		return

	elapsed += delta
	if elapsed >= duration:
		scale = desired_scale
		is_animating = false
		return

	var t = elapsed / duration
	# Evaluate the curve if provided, otherwise linear.
	var sample = bounce_curve.sample(t) if bounce_curve else t
	# Unclamped linear interpolation (matches Unity's LerpUnclamped).
	scale = Vector2.ONE + (desired_scale - Vector2.ONE) * sample