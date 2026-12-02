extends Node

# UI references
@export var room_name_field: LineEdit
@export var save_dropdown: OptionButton
@export var is_private: CheckButton
@export var max_players_field: Slider

# Localized string (simplified - just a plain string)
var new_game_string: String = "New Game"

func _ready():
	# Equivalent of OnEnable
	if room_name_field:
		room_name_field.grab_focus()
	# Populate save dropdown if needed (simplified)
	if save_dropdown:
		save_dropdown.clear()
		save_dropdown.add_item(new_game_string)

func create_room():
	# Simplified single-player: start a new game
	print("Create Room pressed - starting new game")
	# In a real port, this would load the game scene
	# get_tree().change_scene_to_file("res://scenes/game.tscn")

func join_room():
	# Simplified single-player: join a room (or load a save)
	var room_name = room_name_field.text if room_name_field else ""
	if room_name.is_empty():
		print("Please enter a room name.")
		return
	print("Join Room pressed with name: ", room_name)
	# In a real port, this would load a save or scene
