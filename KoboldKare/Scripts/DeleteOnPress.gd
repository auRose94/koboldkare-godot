extends Node

# Reference to the node to delete when Execute() is called.
@export var what: NodePath

func Execute():
	var target = get_node_or_null(what)
	if target:
		target.queue_free()
