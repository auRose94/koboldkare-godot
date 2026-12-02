@tool
extends Node
## Simplified TeamsManager for single-player Godot port.
## Replaces PhotonTeamsManager and its custom editor with a simple node that
## holds team data and provides basic management functions.

## List of team names (parallel to team_codes)
@export var team_names: Array[String] = []
## List of team codes (parallel to team_names)
@export var team_codes: Array[int] = []

func _ready() -> void:
	# Initialize if empty
	if team_names.is_empty() and team_codes.is_empty():
		_initialize_default_teams()

## Returns an array of dictionaries, each with 'name' and 'code' keys.
func get_available_teams() -> Array[Dictionary]:
	var teams: Array[Dictionary] = []
	for i in range(team_names.size()):
		teams.append({
			"name": team_names[i],
			"code": team_codes[i]
		})
	return teams

## Adds a new team with the given name and code.
## Returns true if successful, false if code or name already exists.
func add_team(name: String, code: int) -> bool:
	if name.is_empty() or code < 0:
		return false
	if team_names.has(name) or team_codes.has(code):
		return false
	team_names.append(name)
	team_codes.append(code)
	return true

## Removes a team by its code. Returns true if removed.
func remove_team(code: int) -> bool:
	var index := team_codes.find(code)
	if index == -1:
		return false
	team_names.remove_at(index)
	team_codes.remove_at(index)
	return true

## Gets the team name for a given code, or "" if not found.
func get_team_name(code: int) -> String:
	var index := team_codes.find(code)
	if index == -1:
		return ""
	return team_names[index]

## Gets the team code for a given name, or -1 if not found.
func get_team_code(name: String) -> int:
	var index := team_names.find(name)
	if index == -1:
		return -1
	return team_codes[index]

func _initialize_default_teams() -> void:
	# Example default teams (you can modify or remove this)
	team_names = ["Red", "Blue", "Green"]
	team_codes = [0, 1, 2]