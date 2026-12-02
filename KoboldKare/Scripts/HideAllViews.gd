extends Node

@export var views: Array[Node] = []

func hide_views():
	for view in views:
		view.visible = false
