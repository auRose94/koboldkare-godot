extends Node
## PhotonAnimatorView (ported to Godot 4, single-player)
## This component stores configuration for animator parameter/layer synchronization.
## In this single-player port, no network synchronization is performed.
## It is intended to be attached to a node that also has an AnimationTree child.

class_name PhotonAnimatorView

enum ParameterType {
	FLOAT = 1,
	INT = 3,
	BOOL = 4,
	TRIGGER = 9
}

enum SynchronizeType {
	DISABLED = 0,
	DISCRETE = 1,
	CONTINUOUS = 2
}

class SynchronizedParameter:
	var type: int
	var synchronize_type: int
	var name: String

class SynchronizedLayer:
	var synchronize_type: int
	var layer_index: int

@export var animator_path: NodePath = ^"AnimationTree"
@onready var animator: AnimationTree = get_node_or_null(animator_path)

var trigger_usage_warning_done: bool = false
var synchronized_parameters: Array[SynchronizedParameter] = []
var synchronized_layers: Array[SynchronizedLayer] = []
var raised_discrete_triggers_cache: Array[String] = []

func _ready() -> void:
	if animator == null:
		push_warning("PhotonAnimatorView: No AnimationTree found at path: " + str(animator_path))

func _process(_delta: float) -> void:
	# In single-player, no network synchronization is needed.
	# This method is intentionally left empty.
	pass

# --------------------------------------------------------------------------
# Configuration methods
# --------------------------------------------------------------------------

func cache_discrete_triggers() -> void:
	if animator == null:
		return
	for param in synchronized_parameters:
		if param.synchronize_type == SynchronizeType.DISCRETE and param.type == ParameterType.TRIGGER:
			if animator.get_parameter(param.name):
				raised_discrete_triggers_cache.append(param.name)
				break

func does_layer_synchronize_type_exist(layer_index: int) -> bool:
	return synchronized_layers.any(func(item): return item.layer_index == layer_index)

func does_parameter_synchronize_type_exist(name: String) -> bool:
	return synchronized_parameters.any(func(item): return item.name == name)

func get_synchronized_layers() -> Array[SynchronizedLayer]:
	return synchronized_layers

func get_synchronized_parameters() -> Array[SynchronizedParameter]:
	return synchronized_parameters

func get_layer_synchronize_type(layer_index: int) -> int:
	for layer in synchronized_layers:
		if layer.layer_index == layer_index:
			return layer.synchronize_type
	return SynchronizeType.DISABLED

func get_parameter_synchronize_type(name: String) -> int:
	for param in synchronized_parameters:
		if param.name == name:
			return param.synchronize_type
	return SynchronizeType.DISABLED

func set_layer_synchronized(layer_index: int, synchronize_type: int) -> void:
	for layer in synchronized_layers:
		if layer.layer_index == layer_index:
			layer.synchronize_type = synchronize_type
			return
	var new_layer := SynchronizedLayer.new()
	new_layer.layer_index = layer_index
	new_layer.synchronize_type = synchronize_type
	synchronized_layers.append(new_layer)

func set_parameter_synchronized(name: String, type: int, synchronize_type: int) -> void:
	for param in synchronized_parameters:
		if param.name == name:
			param.synchronize_type = synchronize_type
			return
	var new_param := SynchronizedParameter.new()
	new_param.name = name
	new_param.type = type
	new_param.synchronize_type = synchronize_type
	synchronized_parameters.append(new_param)

# --------------------------------------------------------------------------
# Save/Load stubs (not implemented in single-player port)
# --------------------------------------------------------------------------

func save(node: Node) -> void:
	# Not implemented – no persistence required in this port.
	pass

func load(node: Node) -> void:
	# Not implemented – no persistence required in this port.
	pass