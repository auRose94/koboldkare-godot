extends Control

## ActionHint - Godot 4 port
## Displays the current input binding for a given action,
## switching between keyboard/mouse and gamepad based on last used device.

@export var action_name: String = "ui_accept"  # The action to display
@export var label: Label                        # Optional label to show text
@export var texture_rect: TextureRect           # Optional texture rect for icons (unused in this simplified version)

enum State { KEYBOARD_MOUSE, GAMEPAD }

var state: int = State.KEYBOARD_MOUSE
var switching: bool = false
var last_device: String = "keyboard"  # "keyboard" or "gamepad"

func _ready():
    # Connect to input events to track device changes
    set_process_input(true)
    _switch_to_index(state)

func _input(event):
    # Update last device based on input type
    if event is InputEventKey or event is InputEventMouseButton:
        last_device = "keyboard"
    elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
        last_device = "gamepad"

func _process(_delta):
    if switching:
        return

    # Also check if any gamepad is currently actuated (stick movement, button press)
    if _is_gamepad_actuated():
        if last_device != "gamepad":
            last_device = "gamepad"
    elif _is_keyboard_mouse_actuated():
        if last_device != "keyboard":
            last_device = "keyboard"

    # Switch state if needed
    if last_device == "gamepad" and state != State.GAMEPAD:
        _switch_to_index(State.GAMEPAD)
    elif last_device == "keyboard" and state != State.KEYBOARD_MOUSE:
        _switch_to_index(State.KEYBOARD_MOUSE)

func _is_gamepad_actuated() -> bool:
    # Check all connected gamepads for any button or axis movement
    for device in Input.get_connected_joypads():
        for button in range(JOY_BUTTON_MAX):
            if Input.is_joy_button_pressed(device, button):
                return true
        for axis in range(JOY_AXIS_MAX):
            if abs(Input.get_joy_axis(device, axis)) > 0.25:
                return true
    return false

func _is_keyboard_mouse_actuated() -> bool:
    # Check if any key or mouse button is pressed
    for event in InputMap.action_get_events(action_name):
        if event is InputEventKey or event is InputEventMouseButton:
            if event.pressed:
                return true
    return false

func _switch_to_index(new_state: int):
    switching = true
    state = new_state
    var display_string = _get_binding_string()
    if label:
        label.text = display_string
    if texture_rect:
        # In a full implementation you'd load a texture based on the binding,
        # but here we just hide it and rely on text.
        texture_rect.visible = false
    switching = false

func _get_binding_string() -> String:
    # Get the first matching input event for the current state
    var events = InputMap.action_get_events(action_name)
    for event in events:
        if state == State.KEYBOARD_MOUSE:
            if event is InputEventKey or event is InputEventMouseButton:
                return event.as_text()
        elif state == State.GAMEPAD:
            if event is InputEventJoypadButton or event is InputEventJoypadMotion:
                return event.as_text()
    return ""  # No binding found