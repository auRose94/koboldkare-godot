extends GameEventResponse
class_name GameEventResponseMusicInterrupt

# Converted from Unity C# GameEventResponseMusicInterrupt
# Original used MonoBehaviour owner; Godot uses Node.
func invoke(owner: Node) -> void:
	super.invoke(owner)
	MusicManager.interrupt_static()
