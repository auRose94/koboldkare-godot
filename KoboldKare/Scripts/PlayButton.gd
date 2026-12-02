extends Node
class_name PlayButton

@export var button: Button

func _ready() -> void:
	if button != null:
		button.pressed.connect(_on_button_pressed)

func _on_button_pressed() -> void:
	MainMenu.show_menu_static(MainMenu.MainMenuMode.MAIN_MENU)

func _enter_tree() -> void:
	pass
