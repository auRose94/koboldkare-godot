extends Control

## MultiSelectPanel - Godot 4 port of Unity MultiSelectPanel
## Manages a list of toggle options inside a scroll container.

@export var scroll_rect: ScrollContainer
@export var multi_select_toggle_prefab: PackedScene

var options: Array[MultiSelectOption] = []
var instantiated_options: Array[MultiSelectToggle] = []

# Inner class representing a single option
class MultiSelectOption:
	var label: String
	var enabled: bool
	var on_value_changed: Callable

	func _init(p_label: String = "", p_enabled: bool = false, p_callback: Callable = Callable()):
		label = p_label
		enabled = p_enabled
		on_value_changed = p_callback

func _ready():
	refresh()

func add_option(option: MultiSelectOption) -> void:
	options.append(option)
	refresh()

func remove_option(option: MultiSelectOption) -> void:
	options.erase(option)
	refresh()

func set_options(new_options: Array[MultiSelectOption]) -> void:
	options = new_options.duplicate()
	refresh()

func refresh() -> void:
	# Clear existing toggles
	for toggle in instantiated_options:
		if is_instance_valid(toggle):
			toggle.queue_free()
	instantiated_options.clear()

	# Ensure we have a container to place toggles
	if scroll_rect == null:
		push_error("MultiSelectPanel: scroll_rect is not assigned")
		return

	var content: Node = scroll_rect.get_node("Content") if scroll_rect.has_node("Content") else null
	if content == null:
		push_error("MultiSelectPanel: Content node not found under scroll_rect")
		return

	# Instantiate toggles for each option
	for option in options:
		if multi_select_toggle_prefab == null:
			push_error("MultiSelectPanel: multi_select_toggle_prefab is not assigned")
			return

		var toggle_instance: MultiSelectToggle = multi_select_toggle_prefab.instantiate()
		content.add_child(toggle_instance)
		instantiated_options.append(toggle_instance)
		toggle_instance.set_option(option)
