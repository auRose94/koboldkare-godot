extends Node
## AnimationRandomizer.gd
## Equivalent of Unity's StateMachineBehaviour for setting a random integer
## parameter on an AnimationTree when a specific state is entered.
## Attach this script to a node in the scene, assign the AnimationTree and
## the state name you want to randomize for, and set min/max.

@export var animation_tree: AnimationTree = null
@export var state_name: String = ""
@export var min: int = 0
@export var max: int = 1

func _ready() -> void:
	if animation_tree == null:
		animation_tree = get_parent().get_node_or_null("AnimationTree") as AnimationTree
	if animation_tree == null:
		push_error("AnimationRandomizer: No AnimationTree assigned or found.")
		return
	# Connect to the state machine's state_changed signal
	animation_tree.animation_state_machine.state_changed.connect(_on_state_changed)

func _on_state_changed(new_state: String) -> void:
	if new_state == state_name:
		# Random.Range(min, max) is exclusive of max, so use max-1 for inclusive
		var random_int: int = randi_range(min, max - 1) if max > min else min
		animation_tree.set("parameters/RandomInt", random_int)