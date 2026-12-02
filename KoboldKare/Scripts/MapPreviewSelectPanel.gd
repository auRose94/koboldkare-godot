extends Control

# MapPreviewSelectPanel - Godot 4 port of Unity's MapPreviewSelectPanel
# Handles map selection UI: buttons and preview display.

@export var select_buttons: Array[Button] = []
@export var preview_display: TextureRect

var playable_map: PlayableMap
var parent_ui: MapSelectUI

func _ready() -> void:
	# Connect button signals if not already connected
	for button in select_buttons:
		if not button.pressed.is_connected(_on_button_pressed):
			button.pressed.connect(_on_button_pressed)

func set_map(map: PlayableMap, parent_ui: MapSelectUI) -> void:
	self.parent_ui = parent_ui
	playable_map = map
	# Reconnect buttons to ensure clean state
	for button in select_buttons:
		if button.pressed.is_connected(_on_button_pressed):
			button.pressed.disconnect(_on_button_pressed)
		button.pressed.connect(_on_button_pressed)
	# Set preview texture
	if preview_display and playable_map:
		preview_display.texture = playable_map.get_preview()

func _on_button_pressed() -> void:
	if parent_ui and playable_map:
		parent_ui.on_select_map(playable_map)

# Optional hover handlers (commented out in original)
func _on_pointer_entered() -> void:
	pass

func _on_selected() -> void:
	pass

func _on_submitted() -> void:
	pass
