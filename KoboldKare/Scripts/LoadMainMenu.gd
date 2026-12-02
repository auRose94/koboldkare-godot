extends Node

func _ready():
	# Load the main menu scene
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
