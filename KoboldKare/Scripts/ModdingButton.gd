extends Button

func _ready():
	# Connect the button's pressed signal to our handler
	pressed.connect(_on_click)
	# Connect to the scene_changed signal of the SceneTree
	get_tree().scene_changed.connect(_on_scene_changed)
	# Set initial visibility based on whether we are in a level
	visible = not GameManager.in_level()

func _exit_tree():
	# Disconnect signals to avoid leaks
	if pressed.is_connected(_on_click):
		pressed.disconnect(_on_click)
	if get_tree().scene_changed.is_connected(_on_scene_changed):
		get_tree().scene_changed.disconnect(_on_scene_changed)

func _on_click():
	MainMenu.show_menu_static(MainMenu.MainMenuMode.MODDING)

func _on_scene_changed(_current_scene: Node, _previous_scene: Node) -> void:
	# Toggle visibility based on whether we are in a level
	visible = not GameManager.in_level()
