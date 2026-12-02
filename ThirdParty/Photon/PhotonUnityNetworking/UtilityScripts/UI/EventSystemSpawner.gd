extends Node

func _ready():
	# Check if an EventSystem node already exists
	var existing = get_tree().get_root().find_child("EventSystem", true, false)
	if existing == null:
		var event_system = Node.new()
		event_system.name = "EventSystem"
		get_tree().current_scene.add_child(event_system)