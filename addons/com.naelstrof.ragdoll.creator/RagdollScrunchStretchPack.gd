extends Resource

@export var neutral_clip: Animation
@export var scrunch_clips: Array[Animation] = []
@export var stretch_clips: Array[Animation] = []


func get_scrunch_clips() -> Array[Animation]:
	return scrunch_clips


func get_stretch_clips() -> Array[Animation]:
	return stretch_clips


func get_neutral_clip() -> Animation:
	return neutral_clip