extends Control
## ChatPanel - converted from Unity C# to Godot 4 GDScript
## Handles chat UI, autocomplete, and local chat submission (single-player).

signal output_changed(new_text)

@onready var chat_scroll: ScrollContainer = $ChatScroll
@onready var chat_display: RichTextLabel = $ChatDisplay
@onready var chat_input: LineEdit = $ChatInput
@onready var close_button: Button = $CloseButton
@onready var autocomplete_container: Control = $AutocompleteContainer
@onready var autocomplete_content: VBoxContainer = $AutocompleteContainer/AutocompleteContent
@onready var autocomplete_template: Button = $AutocompleteContainer/AutocompleteContent/AutocompleteTemplate

var current_auto_complete_results: Array = []
var subscribed: bool = false
var _output_text: String = ""

# -----------------------------------------------------------------------------
# Lifecycle
# -----------------------------------------------------------------------------
func _ready() -> void:
	# Connect signals
	close_button.pressed.connect(_on_close_pressed)
	chat_input.text_submitted.connect(_on_text_submitted)
	chat_input.text_changed.connect(_on_text_changed)
	
	# Initial display
	chat_display.text = _get_output()
	output_changed.connect(_on_output_changed)
	
	# Deferred setup to mimic WaitThenSubscribe
	_wait_then_subscribe.call_deferred()

func _process(_delta: float) -> void:
	# Keep focus on the input field
	if not chat_input.has_focus():
		chat_input.grab_focus()

func _exit_tree() -> void:
	_on_close_pressed()

# -----------------------------------------------------------------------------
# Signal handlers
# -----------------------------------------------------------------------------
func _on_close_pressed() -> void:
	# Hide the panel and re-enable controls
	visible = false
	# If we had a main menu reference, we'd call it here
	# MainMenu.show_menu_static(MainMenu.MainMenuMode.NONE)

func _wait_then_subscribe() -> void:
	# Wait a short time, then enable and subscribe
	await get_tree().create_timer(0.1).timeout
	close_button.disabled = false
	# In Godot we don't have InputSystem controls, we use Input actions
	# We'll handle cancel and accept via _unhandled_input or actions
	# For now, just set subscribed
	subscribed = true
	chat_input.grab_focus()

func _on_text_submitted(new_text: String) -> void:
	chat_input.clear()
	chat_scroll.scroll_vertical = 0
	if not new_text.is_empty():
		_send_chat_message(new_text.strip_edges())
	# Close the panel
	_on_close_pressed()

func _on_text_changed(new_text: String) -> void:
	var trimmed = new_text.trim_prefix(" ")
	if trimmed.is_empty() or not trimmed.begins_with("/"):
		autocomplete_container.visible = false
	else:
		autocomplete_container.visible = true
		_clear_auto_complete()
		if trimmed[0] != "/":
			return
		var space_index = trimmed.find(" ")
		if space_index == -1:
			# Still typing the command name
			var commands = _get_commands()
			if _get_cheats_enabled():
				for cmd in commands:
					if cmd.begins_with(trimmed):
						_add_auto_complete_item(CommandRef.new(cmd))
			else:
				_add_auto_complete_item(CommandRef.new("/cheats"))
		else:
			var args = trimmed.split(" ", false)
			var command_name = args[0]
			var matches = _get_commands().filter(func(c): return c.begins_with(command_name))
			var command: String = matches[0] if not matches.is_empty() else ""
			if command == "":
				return
			var arg_index = trimmed.count(" ")
			var last_space = trimmed.rfind(" ")
			var arg_text = trimmed.substr(last_space + 1) if last_space + 1 < trimmed.length() else ""
			var results = _autocomplete_command(command, arg_index, args, arg_text)
			if results.is_empty():
				autocomplete_container.visible = false
			else:
				for res in results:
					_add_auto_complete_item(res)
	_submit_auto_complete_list()

func _on_output_changed(new_text: String) -> void:
	chat_display.text = new_text

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_close_pressed()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		# Accept first autocomplete suggestion if any
		if current_auto_complete_results.size() > 0:
			current_auto_complete_results[0].accept(chat_input)
			get_viewport().set_input_as_handled()

# -----------------------------------------------------------------------------
# Autocomplete helpers
# -----------------------------------------------------------------------------
func _clear_auto_complete() -> void:
	for child in autocomplete_content.get_children():
		if child != autocomplete_template:
			child.queue_free()
	current_auto_complete_results.clear()

func _add_auto_complete_item(cmd) -> void:
	current_auto_complete_results.append(cmd)

func _submit_auto_complete_list() -> void:
	# Sort by label
	current_auto_complete_results.sort_custom(func(a, b): return a.label < b.label)
	for cmd in current_auto_complete_results:
		var instance = autocomplete_template.duplicate()
		autocomplete_content.add_child(instance)
		instance.text = cmd.label
		instance.pressed.connect(cmd.accept.bind(chat_input))
		instance.visible = true

# -----------------------------------------------------------------------------
# Simplified CheatsProcessor / Command system
# -----------------------------------------------------------------------------
func _get_output() -> String:
	return _output_text

func _get_commands() -> Array[String]:
	# In a real implementation, this would come from a command registry
	return ["/help", "/cheats", "/give", "/spawn", "/clear"]

func _get_cheats_enabled() -> bool:
	return true

func _autocomplete_command(command: String, arg_index: int, args: Array, arg_text: String) -> Array:
	# Simplified autocomplete: just return the command itself if it matches
	if arg_index == 0:
		return [CommandRef.new(command)]
	# For other args, could return something else
	return []

func _send_chat_message(msg: String) -> void:
	# In single-player, just output to console and display
	print("Chat: ", msg)
	_output_text += msg + "\n"
	output_changed.emit(_output_text)

# -----------------------------------------------------------------------------
# Command class (inner)
# -----------------------------------------------------------------------------
class CommandRef:
	var label: String
	func _init(p_label: String):
		label = p_label
	func accept(input_field: LineEdit) -> void:
		input_field.text = label + " "
		input_field.caret_column = input_field.text.length()
		input_field.grab_focus()