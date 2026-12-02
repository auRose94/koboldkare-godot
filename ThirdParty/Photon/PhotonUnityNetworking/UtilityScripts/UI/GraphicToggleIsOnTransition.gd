extends Control
# GraphicToggleIsOnTransition
# Ported from Unity's Photon.Pun.UtilityScripts.GraphicToggleIsOnTransition

@export var toggle: BaseButton
@export var normal_on_color: Color = Color.WHITE
@export var normal_off_color: Color = Color.BLACK
@export var hover_on_color: Color = Color.BLACK
@export var hover_off_color: Color = Color.BLACK

var _is_hover: bool = false

func _ready():
    if toggle == null:
        push_error("Toggle not assigned")
        return
    # Connect signals
    toggle.toggled.connect(_on_toggle_value_changed)
    mouse_entered.connect(_on_mouse_entered)
    mouse_exited.connect(_on_mouse_exited)
    # Set initial color
    _update_color()

func _exit_tree():
    if toggle:
        toggle.toggled.disconnect(_on_toggle_value_changed)
    mouse_entered.disconnect(_on_mouse_entered)
    mouse_exited.disconnect(_on_mouse_exited)

func _on_mouse_entered():
    _is_hover = true
    _update_color()

func _on_mouse_exited():
    _is_hover = false
    _update_color()

func _on_toggle_value_changed(_pressed: bool):
    _update_color()

func _update_color():
    if toggle == null:
        return
    var is_on: bool = toggle.button_pressed
    var target_color: Color
    if is_on:
        target_color = hover_on_color if _is_hover else normal_on_color
    else:
        target_color = hover_off_color if _is_hover else normal_off_color
    modulate = target_color