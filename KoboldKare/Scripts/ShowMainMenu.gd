extends Node

func _ready() -> void:
	# Ensure the main menu is displayed if we're not already in MainMenu mode.
	if MainMenu.get_current_mode() != MainMenu.MainMenuMode.MAIN_MENU:
		MainMenu.show_menu_static(MainMenu.MainMenuMode.MAIN_MENU)
		Pauser.set_paused(false)