extends GameEventResponse
class_name GameEventResponseVideoPlayerPlay

@export var target: VideoStreamPlayer

func invoke(owner: Node) -> void:
	super(owner)
	if target:
		target.play()
