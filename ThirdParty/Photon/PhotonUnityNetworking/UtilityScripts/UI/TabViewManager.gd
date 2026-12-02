extends Node
## TabViewManager - A simple tab manager for Godot 4.
## Handles tab activation/deactivation and emits a signal when the selected tab changes.
## Based on the Unity PunCockpit TabViewManager, but adapted for Godot's UI system.

signal tab_changed(tab_id: String)

@export var toggle_group: ButtonGroup
@export var tabs: Array[Dictionary] = []  # Each dictionary should have keys: "id", "toggle", "view"

var _current_tab: Dictionary = {}
var _tab_lut: Dictionary = {}  # Maps toggle -> tab dictionary

func _ready():
	# Build lookup and connect signals
	for tab in tabs:
		var toggle: Button = tab["toggle"]
		var view: Control = tab["view"]
		_tab_lut[toggle] = tab
		
		# Set initial visibility based on toggle state
		view.visible = toggle.button_pressed
		if toggle.button_pressed:
			_current_tab = tab
		
		# Connect toggled signal
		toggle.toggled.connect(_on_toggle_toggled.bind(tab))
	
	# If no tab is pressed, press the first one (optional)
	if _current_tab.is_empty() and tabs.size() > 0:
		tabs[0]["toggle"].button_pressed = true

func _on_toggle_toggled(is_pressed: bool, tab: Dictionary) -> void:
	if not is_pressed:
		return
	# Hide current view
	if _current_tab.has("view"):
		_current_tab["view"].visible = false
	
	# Update current tab to the one that was just pressed
	_current_tab = tab
	_current_tab["view"].visible = true
	
	# Emit signal
	tab_changed.emit(_current_tab["id"])

## Selects a tab by its ID.
func select_tab(id: String) -> void:
	for tab in tabs:
		if tab["id"] == id:
			tab["toggle"].button_pressed = true
			return

## Returns the ID of the currently selected tab.
func get_current_tab_id() -> String:
	if _current_tab.is_empty():
		return ""
	return _current_tab["id"]