extends Button

# Replacing Update() with _process(delta)
func _process(delta):
    pass # State management for interactable button is handled by Godot's built-in system when connected correctly.

func on_clicked():
    ModManager.save_config()