extends Control

# Converted from Unity's ModLoadingPanel.cs
# Uses a simple ModManager autoload (or null) to determine visibility.
# In single-player, mods are considered ready, so the panel hides.

func _process(_delta):
    var mod_manager = get_node_or_null("/root/ModManager")
    if mod_manager and mod_manager.is_ready() and mod_manager.is_finished_loading():
        modulate.a = 0.0
    else:
        modulate.a = 1.0
