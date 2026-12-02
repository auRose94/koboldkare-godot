extends Button

class_name ActionButtonListener

# Static list to keep track of active listeners
static var _action_stack : Array = []

# List of callbacks to invoke on press (can be set in the editor)
@export var on_button_press : Array[Callable] = []

static func has_action() -> bool:
	return _action_stack.size() > 0

func _ready() -> void:
	# Connect the button pressed signal
	pressed.connect(_on_pressed)
	# Add this instance to the stack when enabled
	_action_stack.append(self)
	# Listen for UI cancel input
	get_viewport().gui_input.connect(_on_gui_input)

func _exit_tree() -> void:
	# Remove from stack and disconnect signals
	if self in _action_stack:
		_action_stack.erase(self)
	get_viewport().gui_input.disconnect(_on_gui_input)
	pressed.disconnect(_on_pressed)

func _on_pressed() -> void:
	for callback in on_button_press:
		if callback is Callable and callback.is_valid():
			callback.call(self)

func _on_gui_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _action_stack.is_empty():
		return
	if _action_stack[-1] != self:
		return

	var current_owner = get_viewport().gui_get_focus_owner()
	if current_owner == self:
		# If this button is already focused, trigger its action
		self.emit_signal("pressed")
	elif self.is_visible_in_tree() and self.disabled == false:
		# Otherwise, give focus to the button if no popup is active
		var popup_active = _is_popup_active()
		if not popup_active or _is_parent_popup():
			self.grab_focus()

func _is_popup_active() -> bool:
	for node in get_tree().get_nodes_in_group("popup"):
		if node.visible and node.has_method("is_open") and node.is_open():
			return true
	return false

func _is_parent_popup() -> bool:
	var parent = self.get_parent()
	while parent:
		if parent is Popup:
			return true
		parent = parent.get_parent()
	return false