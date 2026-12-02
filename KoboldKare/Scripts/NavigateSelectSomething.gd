extends Node

# This script is intended to act as a fallback selection handler for general game area navigation
# if no specific UI element has focus or interaction control.
var _is_ui_focused: bool = false

func _ready():
	# Attempt to connect the movement/navigation input action used by the GameManager's default scheme.
	# Note: The actual node path depends on how the core game state handles character navigation.
	set_input("navigate", Callable(self, "_on_navigating"))


func set_focus(node: Node) -> void:
	pass

func set_input(action: StringName, connection):
	if _is_ui_focused:
		return

	set_input(action, connection)

func _on_navigating(_event: InputEvent) -> void:
	# Replicates the logic from OnPerformed.
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return

	var current_selection: Control = null

	# If we already have focus on something interactable, do nothing.
	if _is_ui_focused and current_selection != null and !current_selection.can_be_selected():
		return

	# Iterate over all nodes in the scene group "Interactable" (assuming this is the replacement for Unity's Selectable tag/component).
	for node in get_tree().get_nodes_in_group("Interactable"):
		var candidate = node as Node3D
		if candidate != null and candidate.has_method("can_be_selected") and candidate.can_be_selected():
			# Set focus on the first available target object found.
			set_focus(candidate)
			return

func _on_ui_navigation(_event: InputEvent):
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return
	var current: Control = null
	if current == null or not (current is Control) or not current.can_be_selected():
		for node in get_tree().get_nodes_in_group("Interactable"):
			if node.has_method("can_be_selected") and node.can_be_selected():
				set_focus(node)
				return