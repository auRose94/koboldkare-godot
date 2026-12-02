extends Node3D

## ButtonUsable - A simple usable button that triggers responses.
## Replaces Unity's ButtonUsable with a Godot 4 equivalent.

signal used

@export var on_use_responses: Array[Callable] = []
@export var button_sprite: Texture2D

func _ready():
	# No runtime sanitization needed; responses are set via editor or code.
	pass

func use():
	used.emit()
	for response in on_use_responses:
		response.call(self)

func get_sprite(kobold) -> Texture2D:
	return button_sprite
