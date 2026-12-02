class_name GameEventResponseVideoPlayerPause
extends GameEventResponse

@export var target: VideoStreamPlayer

func invoke(owner: Node) -> void:
	super.invoke(owner)
	if target:
		target.pause()
