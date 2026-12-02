class_name GameEventResponseAudioSourceEnable
extends GameEventResponse

@export var target: AudioStreamPlayer
@export var enabled: bool

func invoke(owner: Node) -> void:
	super.invoke(owner)
	if target:
		target.playing = enabled
