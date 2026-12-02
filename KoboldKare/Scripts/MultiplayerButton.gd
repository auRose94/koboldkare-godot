extends Node

# This class handles connecting to network lobby and main menu scenes.
# Networking parts are simplified as this project is single-player Godot.
@export var multiplayer_manager: MultiplayerManager

func _ready() -> void:
    # Find the button component on this node or its children
    var button = get_node("Button")
    if button:
        button.connect("pressed", Callable(self, "_on_button_pressed"))

# Connect to scene changed signal
func _enter_tree() -> void:
    get_tree().connect("current_scene_changed", _on_scene_changed)


func _exit_tree() -> void:
    get_tree().disconnect("current_scene_changed", _on_scene_changed)

# Called when the scene changes (Godot signal equivalent to SceneManager.activeSceneChanged -= OnSceneChange;)
func _on_scene_changed(new_game_manager):
    var gm = get_tree().root.get_node_or_null("GameManager")
    if gm:
        process_mode = Node.PROCESS_MODE_DISABLED if gm.in_level() else Node.PROCESS_MODE_ALWAYS
    else:
        process_mode = Node.PROCESS_MODE_ALWAYS


func _on_button_pressed() -> void:
    if multiplayer_manager:
        multiplayer_manager.join_lobby("") # Simplified network join lobby call
    get_tree().call_group("MainMenu", "show_menu_static", MainMenu.MainMenuMode.MULTIPLAYER)