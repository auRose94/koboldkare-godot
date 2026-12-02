class_name GameEventResponseParticleSystemSendEvent
extends Node

# Structure to hold a target node and an event name.
# In Unity this was a serializable struct with VisualEffect and string.
# In Godot, we use a dictionary with keys "target" and "event_name".
var targets: Array = []  # Each element: { "target": Node, "event_name": String }

# Called when the event response is invoked.
# owner is the MonoBehaviour equivalent (Node) that triggered this response.
func invoke(owner: Node) -> void:
	# If there is a base class, call its invoke here.
	# For now, we do nothing as we don't have a base class in this simplified port.
	
	for pair in targets:
		var target_node: Node = pair.get("target")
		var event_name: String = pair.get("event_name")
		
		if target_node == null:
			continue
		
		# Try to call a method named "send_event" on the target.
		if target_node.has_method("send_event"):
			target_node.call("send_event", event_name)
		else:
			# Fallback: if it's a particle system, restart it.
			if target_node is GPUParticles3D or target_node is CPUParticles3D:
				target_node.restart()
			else:
				push_warning("GameEventResponseParticleSystemSendEvent: Target node '%s' does not have a 'send_event' method and is not a particle system." % target_node.name)
