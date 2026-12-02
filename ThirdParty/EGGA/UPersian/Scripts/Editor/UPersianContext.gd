extends EditorPlugin

# This script replicates the functionality of the Unity UPersianContext editor script.
# It adds menu items under "Tools" to create RTL (Right-to-Left) UI elements.
# In Godot, RTL support is not built-in; we create standard controls with a placeholder
# RTL property. For a full implementation, you would replace these with custom controls.

func _enter_tree() -> void:
	add_tool_menu_item("Create RTL InputField", _create_rtl_input_field)
	add_tool_menu_item("Create RTL Text", _create_rtl_text)
	add_tool_menu_item("Create RTL Button", _create_rtl_button)
	add_tool_menu_item("Create RTL Toggle", _create_rtl_toggle)

func _exit_tree() -> void:
	remove_tool_menu_item("Create RTL InputField")
	remove_tool_menu_item("Create RTL Text")
	remove_tool_menu_item("Create RTL Button")
	remove_tool_menu_item("Create RTL Toggle")

func _create_rtl_input_field() -> void:
	var parent = _find_correct_parent()
	if parent == null:
		return
	var input_field = LineEdit.new()
	input_field.name = "RTL InputField"
	input_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(input_field)
	input_field.owner = get_editor_interface().get_edited_scene_root()

func _create_rtl_text() -> void:
	var parent = _find_correct_parent()
	if parent == null:
		return
	var text = Label.new()
	text.name = "RTL Text"
	text.text = "RTL Text"
	parent.add_child(text)
	text.owner = get_editor_interface().get_edited_scene_root()

func _create_rtl_button() -> void:
	var parent = _find_correct_parent()
	if parent == null:
		return
	var button = Button.new()
	button.name = "RTL Button"
	button.text = "RTL Button"
	parent.add_child(button)
	button.owner = get_editor_interface().get_edited_scene_root()

func _create_rtl_toggle() -> void:
	var parent = _find_correct_parent()
	if parent == null:
		return
	var toggle = CheckBox.new()
	toggle.name = "RTL Toggle"
	toggle.text = "RTL Toggle"
	parent.add_child(toggle)
	toggle.owner = get_editor_interface().get_edited_scene_root()

func _find_correct_parent() -> Node:
	var canvas = _find_canvas()
	if canvas == null:
		printerr("No Canvas found in the scene.")
		return null
	var selection = get_editor_interface().get_selection().get_selected_nodes()
	if selection.size() == 0:
		return canvas
	var selected = selection[0]
	if selected is Control:
		return selected
	return canvas

func _find_canvas() -> Control:
	var root = get_editor_interface().get_edited_scene_root()
	if root == null:
		return null
	var canvas = root.find_child("Canvas", true, false)
	if canvas is Control:
		return canvas
	# If no Canvas node exists, create one at root
	var new_canvas = Control.new()
	new_canvas.name = "Canvas"
	root.add_child(new_canvas)
	new_canvas.owner = root
	return new_canvas