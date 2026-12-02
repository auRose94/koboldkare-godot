extends Node

# Menu modes
enum MenuMode { NONE, LOADING, MAIN_MENU }

func _ready():
	# Connect to map loading signals
	MapLoader.instance.map_start_load.connect(_on_map_start_load)
	MapLoader.instance.map_completed.connect(_on_map_completed)

func _exit_tree():
	# Disconnect to avoid leaks
	if MapLoader.instance != null and MapLoader.instance.map_start_load.is_connected(_on_map_start_load):
		MapLoader.instance.map_start_load.disconnect(_on_map_start_load)
	if MapLoader.instance != null and MapLoader.instance.map_completed.is_connected(_on_map_completed):
		MapLoader.instance.map_completed.disconnect(_on_map_completed)

func _on_map_start_load():
	MainMenu.instance.show_menu(MenuMode.LOADING)

func _on_map_completed():
	if GameManager.in_level():
		MainMenu.instance.show_menu(MenuMode.NONE)
	else:
		MainMenu.instance.show_menu(MenuMode.MAIN_MENU)
