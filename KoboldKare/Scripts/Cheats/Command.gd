class_name Command
extends RefCounted

# Inner class for autocomplete results
class AutocompleteResult:
	var label: String
	var value: String

	func _init(label: String = "", value: String = ""):
		if label == "":
			self.label = value
			self.value = value
		else:
			self.label = label
			self.value = value

	func accept(input: LineEdit) -> void:
		var last_space = input.text.rfind(" ")
		if last_space < 0:
			input.text = value + " "
		else:
			input.text = input.text.substr(0, last_space) + " " + value + " "
		input.caret_column = input.text.length()
		input.selection_anchor_column = input.text.length()
		input.selection_focus_column = input.text.length()
		# Force label update is not needed in Godot

@export var description: String = ""

func get_arg0() -> String:
	return "null"

func get_description() -> String:
	return description

func execute(output: String, k, args: Array) -> void:
	pass

func on_validate() -> void:
	pass

func autocomplete(argument_index: int, arguments: Array, text: String) -> Array:
	return []
