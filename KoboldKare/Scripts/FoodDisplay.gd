extends Node3D
# FoodDisplay.gd
# Ported from Unity's FoodDisplay.cs

# Reference to the node to scale (defaults to self)
@export var size_inflater_path: NodePath = ^""
@onready var size_inflater: Node3D = get_node_or_null(size_inflater_path) if size_inflater_path else self

# Reference to the parent container (GenericReagentContainer equivalent)
var container: Node = null

func _ready():
	# Find the container in the parent hierarchy
	container = _find_container()
	if container:
		# Connect to the container's signal if it exists
		if container.has_signal("contents_changed"):
			container.connect("contents_changed", Callable(self, "_on_reagents_changed"))
		# Initial update
		_on_reagents_changed(container.get_contents(), null)

func _exit_tree():
	if container and container.has_signal("contents_changed"):
		container.disconnect("contents_changed", Callable(self, "_on_reagents_changed"))

func _find_container():
	# Traverse up the parent chain to find a node with a get_contents method
	var node = get_parent()
	while node:
		if node.has_method("get_contents"):
			return node
		node = node.get_parent()
	return null

func _on_reagents_changed(contents, inject_type):
	# Compute size based on volume
	if container:
		var volume = container.volume
		var size = 0.5 + log(1.0 + volume / 20.0) / log(2.0)
		if size_inflater:
			size_inflater.scale = Vector3(size, size, size)
