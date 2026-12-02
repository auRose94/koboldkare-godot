extends RefCounted
class_name PunPlayerScores

## Simplified scoring system for single-player.
## Replaces Photon PunPlayerScores and ScoreExtensions.

const PlayerScoreProp = "score"

static func set_score(player: Dictionary, new_score: int) -> void:
	player[PlayerScoreProp] = new_score

static func add_score(player: Dictionary, score_to_add: int) -> void:
	var current: int = get_score(player)
	current += score_to_add
	player[PlayerScoreProp] = current

static func get_score(player: Dictionary) -> int:
	return player.get(PlayerScoreProp, 0)