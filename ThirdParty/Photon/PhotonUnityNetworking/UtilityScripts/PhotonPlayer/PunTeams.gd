extends Node
# PunTeams - simplified for single-player Godot 4
# Original Unity C# script: Photon.Pun.UtilityScripts.PunTeams
# This port removes all Photon networking and focuses on local team management.

enum Team { NONE, RED, BLUE }

const TEAM_PLAYER_PROP = "team"

# Static dictionary mapping each team to a list of player IDs (strings).
# In single-player, we only ever have one local player, but we keep the structure for clarity.
static var players_per_team: Dictionary = {}

func _ready():
	_init_teams()

func _exit_tree():
	players_per_team.clear()

# Initialize the dictionary with empty arrays for each team.
func _init_teams():
	players_per_team.clear()
	for team in Team.values():
		players_per_team[team] = []

# Set the local player's team (single-player convenience).
func set_local_player_team(team: Team):
	_init_teams()
	players_per_team[team].append("local_player")

# Get the local player's current team.
func get_local_player_team() -> Team:
	for team in players_per_team:
		if "local_player" in players_per_team[team]:
			return team
	return Team.NONE

# Static helper to get a player's team from the dictionary.
static func get_team(player_id: String) -> Team:
	for team in players_per_team:
		if player_id in players_per_team[team]:
			return team
	return Team.NONE

# Static helper to set a player's team, removing them from any previous team.
static func set_team(player_id: String, team: Team):
	for t in players_per_team:
		players_per_team[t].erase(player_id)
	players_per_team[team].append(player_id)