extends Control
## A simple placeholder for the network simulation GUI.
## Since this is a single-player Godot project, network simulation is not available.

class_name LagSimulationGui

var window_rect = Rect2(0, 100, 120, 100)
var window_id = 101
var is_visible = true

func _ready():
    # Build the UI
    var panel = Panel.new()
    panel.position = window_rect.position
    panel.size = window_rect.size
    add_child(panel)
    
    var label = Label.new()
    label.text = "Network simulation not available"
    label.position = Vector2(10, 10)
    panel.add_child(label)
    
    var toggle_button = Button.new()
    toggle_button.text = "Hide"
    toggle_button.position = Vector2(10, 30)
    toggle_button.pressed.connect(_on_toggle_pressed)
    panel.add_child(toggle_button)
    
    # Apply initial visibility
    visible = is_visible

func _on_toggle_pressed():
    is_visible = !is_visible
    visible = is_visible