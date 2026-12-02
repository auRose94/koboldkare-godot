class_name TextToggleIsOnTransition
extends Label
# TextToggleIsOnTransition for Godot 4
# Converts from Unity's TextToggleIsOnTransition script.

@export var toggle: CheckButton
@export var normal_on_color: Color = Color.WHITE
@export var normal_off_color: Color = Color.BLACK
@export var hover_on_color: Color = Color.BLACK
@export var hover_off_color: Color = Color.BLACK

var is_hover: bool = false

func _ready():
	if toggle:
		# Set initial color
		_on_toggled(toggle.button_pressed)
		toggle.toggled.connect(_on_toggled)
		# Connect hover signals
		mouse_entered.connect(_on_mouse_entered)
		mouse_exited.connect(_on_mouse_exited)
	else:
		push_error("Toggle not assigned in TextToggleIsOnTransition")

func _exit_tree():
	if toggle:
		toggle.toggled.disconnect(_on_toggled)
	mouse_entered.disconnect(_on_mouse_entered)
	mouse_exited.disconnect(_on_mouse_exited)

func _on_toggled(is_on: bool):
	# Determine color based on hover state and toggle state
	var color: Color
	if is_on:
		color = hover_on_color if is_hover else normal_on_color
	else:
		color = hover_off_color if is_hover else normal_off_color
	self.add_theme_color_override("font_color", color)

func _on_mouse_entered():
	is_hover = true
	# Update color based on current toggle state
	_on_toggled(toggle.button_pressed if toggle else false)

func _on_mouse_exited():
	is_hover = false
	_on_toggled(toggle.button_pressed if toggle else false)