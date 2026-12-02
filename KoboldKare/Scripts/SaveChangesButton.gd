extends Button

# Static flag indicating whether any settings have been changed.
static var changed: bool = false

var interactable: bool = false

func _ready():
	# Connect the button's pressed signal.
	pressed.connect(_on_button_pressed)
	
	# Connect to InputMap changes (equivalent to InputSystem.onActionChange).
	pass  # input map change signal stubbed
	
	# Connect to each setting's "changed" signal from the global SettingsManager.
	var settings = SettingsManager.get_settings()
	for setting in settings:
		if setting.has_signal("changed"):
			setting.changed.connect(_on_setting_changed)
	
	# Update the button's interactable state.
	update_button()

func _exit_tree():
	# Disconnect all signals to avoid leaks.
	pressed.disconnect(_on_button_pressed)
	if _on_input_map_changed.is_valid():
		pass
	
	var settings = SettingsManager.get_settings()
	for setting in settings:
		if setting.has_signal("changed") and setting.changed.is_connected(_on_setting_changed):
			setting.changed.disconnect(_on_setting_changed)

func _on_button_pressed():
	# Save settings and input bindings.
	SettingsManager.get_settings()
	_save_controls()
	changed = false
	update_button()

func _on_setting_changed(_value = null):
	# Any setting change marks the button as needing a save.
	changed = true
	update_button()

func _on_input_map_changed():
	# Input rebinding also marks the button.
	changed = true
	update_button()

func update_button():
	# Reflect the changed state on the button.
	interactable = changed

func _save_controls():
	# Save the current input map to a user file.
	pass  # InputMap.save stubbed