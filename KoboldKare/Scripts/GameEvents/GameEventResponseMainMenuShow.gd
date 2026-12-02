extends Node
class_name GameEventResponseMainMenuShow

## Enum for menu modes (mirrors Unity's MainMenu.MainMenuMode)
enum MainMenuMode {
	MAIN,
	OPTIONS,
	CREDITS,
	QUIT
}

## The menu mode to show
@export var menu: MainMenuMode = MainMenuMode.MAIN

## Called when the event is invoked
func invoke(owner: Node) -> void:
	# Call the static method on MainMenu to show the menu
	MainMenu.show_menu_static(menu)
