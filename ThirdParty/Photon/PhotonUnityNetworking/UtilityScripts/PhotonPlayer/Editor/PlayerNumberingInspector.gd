extends Node
# PlayerNumbering simplified for single-player Godot.
# Original Unity script was a custom inspector for Photon's PlayerNumbering.
# Network layer omitted; this just holds a player number.

signal player_number_changed(new_number)

var player_number: int = 0

func set_player_number(new_number: int) -> void:
	if player_number != new_number:
		player_number = new_number
		emit_signal("player_number_changed", new_number)