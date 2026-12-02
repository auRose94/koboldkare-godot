extends Node
class_name GameEventResponseAudioSourcePlayOneShot

@export var target: AudioStreamPlayer
@export var clip: AudioStream

func invoke(owner: Node) -> void:
	if target and clip:
		target.stream = clip
		target.play()
