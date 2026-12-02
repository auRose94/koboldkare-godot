extends Button

func _ready() -> void:
	# Connect the button press to our handler
	pressed.connect(_on_pressed)
	
	# Listen for scene changes to update visibility
	get_tree().node_added.connect(_on_scene_changed)
	
	# Initial visibility based on whether we are in a level
	self.visible = GameManager.in_level()


func _exit_tree() -> void:
	# Disconnect signals when the node is removed
	if pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)
	if get_tree().node_added.is_connected(_on_scene_changed):
		get_tree().node_added.disconnect(_on_scene_changed)


func _on_scene_changed(previous: Node, current: Node) -> void:
	# Update visibility whenever the active scene changes
	self.visible = GameManager.in_level()


func _on_pressed() -> void:
	MainMenu.show_menu_static(MainMenu.MainMenuMode.NONE)
	Pauser.set_paused(false)