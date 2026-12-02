extends Button
class_name ButtonModsSetAllActive

@export var active: bool = false

func _ready():
	pressed.connect(_on_pressed)

func _on_pressed():
	ModManager.AllModsSetActive(active)