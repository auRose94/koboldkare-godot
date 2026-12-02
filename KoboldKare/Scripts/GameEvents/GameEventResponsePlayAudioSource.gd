extends Node
class_name GameEventResponsePlayAudioSource

@export var target: AudioStreamPlayer3D

func invoke(owner: Node) -> void:
	if target:
		target.play()
