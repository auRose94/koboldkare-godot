extends Node
## BaseInput.gd - Ported from Unity BaseInput.cs
## Abstract base class for input handling. Provides a unified interface
## for reading input actions across different input backends (Unity Input,
## Godot InputMap, custom remapping).

class_name BaseInput

## Input axes exposed by the input system
var horizontal: float = 0.0
var vertical: float = 0.0
var mouse_x: float = 0.0
var mouse_y: float = 0.0
var mouse_position: Vector2 = Vector2.ZERO

## Triggered input events
var input_pressed: bool = false
var input_released: bool = false
var input_changed: float = 0.0

## Dead zone for analog inputs
@export var dead_zone: float = 0.2

## Raw input values (before dead zone)
var raw_horizontal: float = 0.0
var raw_vertical: float = 0.0
var raw_mouse_x: float = 0.0
var raw_mouse_y: float = 0.0

## Current input device type
enum InputDevice { KeyboardMouse, Gamepad, Touch, Custom }
var current_device: InputDevice = InputDevice.KeyboardMouse

## Called when input values change
signal input_changed_signal

## Called when a trigger input is pressed
signal trigger_pressed

## Called when a trigger input is released
signal trigger_released

func _init() -> void:
	pass

## Read input from the current input backend
func read_input() -> void:
	pass

## Apply dead zone to an axis value
func apply_dead_zone(value: float) -> float:
	if absf(value) < dead_zone:
		return 0.0
	return value

## Get the current input direction (normalized)
func get_input_direction() -> Vector2:
	return Vector2(horizontal, vertical).normalized() if horizontal != 0 or vertical != 0 else Vector2.ZERO

## Check if any input is active
func has_input() -> bool:
	return horizontal != 0 or vertical != 0 or mouse_x != 0 or mouse_y != 0

## Reset all input values
func reset_input() -> void:
	horizontal = 0.0
	vertical = 0.0
	mouse_x = 0.0
	mouse_y = 0.0
	raw_horizontal = 0.0
	raw_vertical = 0.0
	raw_mouse_x = 0.0
	raw_mouse_y = 0.0
	input_pressed = false
	input_released = false
	input_changed = 0.0

## Override in derived classes to implement specific input backends
func _process(_delta: float) -> void:
	read_input()
