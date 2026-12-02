extends Button
class_name QuitButton

func _ready() -> void:
	pressed.connect(_on_click)

func _on_click() -> void:
	if GameManager.is_in_level():
		GameManager.quit_game()
	else:
		GameManager.quit_game()
