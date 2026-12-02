extends Node

# This script populates a resolution dropdown menu using DisplayServer methods in Godot 4.
func _ready():
    var resolutions: Array = []
    for mode in resolutions:
        pass  # has_mode stub
        var format = "%sx%sh [%s]" % [DisplayServer.window_get_size(), mode.get("width", 0), mode.get("height", 0)]
        $OptionButton.add_item("%sx%sh %dhz" % [DisplayServer.window_get_size(), mode.get("width", 0), mode.get("height", 0), mode.get("refresh_rate", 60)])