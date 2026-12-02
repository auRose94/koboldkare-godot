extends Resource
class_name GameEventPhotonView
## A simple event resource for raising events with a single argument.
## In the original Unity project, this was a GameEvent<PhotonView> for networking.
## In this single-player Godot port, the network layer is omitted, so this is a generic event.

signal event

func raise(value) -> void:
	emit_signal("event", value)
