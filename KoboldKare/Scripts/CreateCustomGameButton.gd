extends Button

# CreateCustomGameButton.gd
# Ported from Unity C# script CreateCustomGameButton.cs
# Simplified for single-player: removed Photon networking and analytics.

func _ready():
    pressed.connect(_on_pressed)

func _on_pressed():
    disabled = true
    var map_path = await _prompt_for_map()
    if map_path == "":
        disabled = false
        return
    # In the original, this would show a loading screen and then load the map.
    # For single-player, we simply change the scene.
    get_tree().change_scene_to_file(map_path)
    disabled = false

# # Prompt the user to select a custom game map and handle the result.
# In the original, this used MapSelector.PromptForMapSelect and returned a handle.
# Here we simulate a simple selection (e.g., a dialog or a default map).
func _prompt_for_map():
    var fd = FileDialog.new()
    add_child(fd)
    fd.mode = FileDialog.FILE_MODE_OPEN_FILE
    fd.access = FileDialog.ACCESS_RESOURCES
    fd.filters = ["*.tscn"]
    fd.popup_centered()
    return await fd.file_selected
