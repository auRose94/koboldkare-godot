extends Control

# Enum matching the original ModManager.ModStatus
enum ModStatus {
	INITIALIZING,
	WAITING_FOR_DOWNLOADS,
	SCANNING_FOR_MODS,
	UNLOADING_MODS,
	LOADING_MODS,
	LOADING_ASSETS,
	INSPECTING_FOR_ERRORS,
	READY
}

# Exported UI references
@export var group: Control
@export var label: Label

# Exported localized string keys (or direct strings)
@export var init_text: String = "Initializing..."
@export var waiting_for_downloads_text: String = "Waiting for downloads..."
@export var scanning_for_mods_text: String = "Scanning for mods..."
@export var unloading_mods_text: String = "Unloading mods..."
@export var loading_mods_text: String = "Loading mods..."
@export var importing_assets_text: String = "Importing assets..."
@export var checking_for_errors_text: String = "Checking for errors..."
@export var ready_text: String = "Ready"

# Internal state
var last_status: int = -1

func _ready():
	# If not assigned, try to find them in the scene
	if not group:
		group = get_node("Group") as Control
	if not label:
		label = get_node("Label") as Label
	# Initialize alpha to 0 (hidden)
	if group:
		group.modulate.a = 0.0

func _process(_delta):
	# Get current status from ModManager (assumed to be a singleton)
	var current_status: int = ModManager.get_status()
	if current_status == last_status:
		return
	last_status = current_status

	# Show the group by default
	if group:
		group.modulate.a = 1.0

	# Set the label text based on status
	var text_to_set: String = ""
	match current_status:
		ModStatus.INITIALIZING:
			text_to_set = init_text
		ModStatus.WAITING_FOR_DOWNLOADS:
			text_to_set = waiting_for_downloads_text
		ModStatus.SCANNING_FOR_MODS:
			text_to_set = scanning_for_mods_text
		ModStatus.UNLOADING_MODS:
			text_to_set = unloading_mods_text
		ModStatus.LOADING_MODS:
			text_to_set = loading_mods_text
		ModStatus.LOADING_ASSETS:
			text_to_set = importing_assets_text
		ModStatus.INSPECTING_FOR_ERRORS:
			text_to_set = checking_for_errors_text
		ModStatus.READY:
			text_to_set = ready_text
			# Hide the group when ready
			if group:
				group.modulate.a = 0.0
		_:
			text_to_set = ""

	if label:
		label.text = text_to_set
