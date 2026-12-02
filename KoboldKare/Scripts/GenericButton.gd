extends Button
class_name GenericButton

@export var on_press: Array[Callable] = []

func _ready() -> void:
	pressed.connect(_on_pressed)

func _on_pressed() -> void:
	for cb in on_press:
		if cb is Callable and cb.is_valid():
			cb.call()
