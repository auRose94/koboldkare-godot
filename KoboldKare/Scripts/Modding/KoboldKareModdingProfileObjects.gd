@tool
extends EditorInspectorPlugin

# Custom inspector for KoboldKareModdingProfile.
# This is a Godot 4 port of the Unity editor script.
# Network-related features (Steam Workshop upload) are omitted for single-player.

var help_box: Label
var target_profile: Object

func _parse_begin(object):
	if object is KoboldKareModdingProfile:
		target_profile = object
		help_box = Label.new()
		help_box.text = "Press one of the buttons below to get started!"
		add_custom_control(help_box)
		
		var build_button = Button.new()
		build_button.text = "Build"
		build_button.tooltip_text = "Builds the mod content into the build folder."
		build_button.pressed.connect(_on_build_pressed)
		add_custom_control(build_button)
		
		# Only show these buttons when editing a single object
		if not _is_multi_edit():
			var upload_button = Button.new()
			upload_button.text = "Upload To Steam"
			upload_button.tooltip_text = "Creates a Steam workshop item if one doesn't exist, then uploads the built mod content and metadata (name, description, etc)."
			upload_button.pressed.connect(_on_upload_pressed)
			add_custom_control(upload_button)
			
			var upload_content_button = Button.new()
			upload_content_button.text = "Upload Content Only"
			upload_content_button.tooltip_text = "Uploads only the mod content, not the metadata (name, description, etc). Useful if you've edited the mod in Steam Workshop directly."
			upload_content_button.pressed.connect(_on_upload_content_pressed)
			add_custom_control(upload_content_button)
			
			var show_build_folder_button = Button.new()
			show_build_folder_button.text = "Show Build Folder"
			show_build_folder_button.pressed.connect(_on_show_build_folder_pressed)
			add_custom_control(show_build_folder_button)
			
			var show_workshop_item_button = Button.new()
			show_workshop_item_button.text = "Show Steam Workshop Item"
			show_workshop_item_button.tooltip_text = "Opens your web browser to the Steam Workshop page for this mod."
			show_workshop_item_button.pressed.connect(_on_show_workshop_item_pressed)
			add_custom_control(show_workshop_item_button)
		
		# Connect to status changed signal
		if target_profile.has_signal("status_changed"):
			target_profile.status_changed.connect(_on_status_changed)

func _parse_end(object):
	if target_profile and target_profile.has_signal("status_changed"):
		target_profile.status_changed.disconnect(_on_status_changed)

func _is_multi_edit() -> bool:
	# In Godot, we can't easily know if multiple objects are selected.
	# Return false for simplicity.
	return false

func _on_build_pressed():
	if target_profile:
		target_profile.build()

func _on_upload_pressed():
	if target_profile:
		# Network upload omitted for single-player.
		print("Upload to Steam is not supported in this single-player port.")

func _on_upload_content_pressed():
	if target_profile:
		# Network upload omitted for single-player.
		print("Upload content only is not supported in this single-player port.")

func _on_show_build_folder_pressed():
	if target_profile:
		var folder = target_profile.get_build_folder()
		if folder != "":
			OS.shell_open(folder)

func _on_show_workshop_item_pressed():
	if target_profile:
		# Network omitted; just print a message.
		print("Steam Workshop item page is not available in single-player.")

func _on_status_changed(message_type: int, message: String):
	if help_box:
		help_box.text = message
		# Optionally set color based on message_type (0=info, 1=warning, 2=error)
		match message_type:
			0:
				help_box.modulate = Color.WHITE
			1:
				help_box.modulate = Color.YELLOW
			2:
				help_box.modulate = Color.RED
			_:
				help_box.modulate = Color.WHITE
