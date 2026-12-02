extends Node3D

## SaveSlot Widget
## Displays save slot information
## Interacts with user to load or delete game data.

@export var seconds_unit: StringName = "Seconds"
@export var minutes_unit: StringName = "Minutes"
@export var hours_unit: StringName = "Hours"
@export var days_unit: StringName = "Days"
@export var years_unit: StringName = "Years"

# Localized string key used for confirmation popups.
const LOAD_CONFIRMATION_TITLE: String = "Loading Game Progress Confirmation"
const DELETE_CONFIRMATION_MESSAGE: String = "Are you sure you want to delete this save file?"

@export var time_ago_text: Label
@export var save_name_label: Label

var data: SaveData

func _setup_slot(slot_data: SaveData) -> void:
	data = slot_data

# Called when the node enters the scene tree.
func _ready():
	if not has_node("Container/OptionsDisplay"):
		set_visible(false)
		return

	_setup_slot(null)