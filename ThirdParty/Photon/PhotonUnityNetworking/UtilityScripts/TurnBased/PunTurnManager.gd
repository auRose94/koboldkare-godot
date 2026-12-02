# TurnManager.gd
# Simplified turn-based manager for single-player Godot (ported from Photon PunTurnManager).
# Manages turn progression, timing, and player moves.

extends Node

# Signals for turn events (replaces IPunTurnManagerCallbacks interface)
signal turn_begins(turn)
signal turn_completed(turn)
signal player_move(player_id, turn, move)
signal player_finished(player_id, turn, move)
signal turn_time_ends(turn)

# Turn duration in seconds
var turn_duration: float = 20.0

# Current turn index (0 means no turn started)
var turn: int = 0

# Timestamp (ms) when the current turn started
var turn_start_time: int = 0

# List of player IDs that have finished the current turn (single-player: just [0] if finished)
var finished_players: Array = []

# Internal flag to avoid multiple time-end notifications
var _is_over_call_processed: bool = false

func _ready():
	# Initialize if needed
	pass

func _process(delta):
	# Check if the turn has timed out
	if turn > 0 and is_over() and not _is_over_call_processed:
		_is_over_call_processed = true
		emit_signal("turn_time_ends", turn)

# Returns elapsed time in current turn (seconds)
func elapsed_time_in_turn() -> float:
	return (Time.get_ticks_msec() - turn_start_time) / 1000.0

# Returns remaining seconds in current turn (0 if over)
func remaining_seconds_in_turn() -> float:
	return max(0.0, turn_duration - elapsed_time_in_turn())

# Returns true if the current turn is over (time elapsed >= duration)
func is_over() -> bool:
	return remaining_seconds_in_turn() <= 0.0

# Returns true if all players (single-player: the one player) have finished the turn
func is_completed_by_all() -> bool:
	return turn > 0 and finished_players.size() >= 1

# Returns true if the local player (ID 0) has finished the current turn
func is_finished_by_me() -> bool:
	return finished_players.has(0)

# Starts a new turn (increments turn index, resets state)
func begin_turn():
	turn += 1
	_is_over_call_processed = false
	finished_players.clear()
	turn_start_time = Time.get_ticks_msec()
	emit_signal("turn_begins", turn)

# Sends a move (and optionally finishes the turn) for the local player
func send_move(move, finished: bool):
	if is_finished_by_me():
		print("Can't SendMove. Turn is finished by this player.")
		return
	# Process locally (player ID 0)
	_process_on_event(finished, move, 0)

# Checks if a specific player (by ID) has finished the current turn
func get_player_finished_turn(player_id: int) -> bool:
	return finished_players.has(player_id)

# Internal event processing (replaces Photon event handling)
func _process_on_event(finished: bool, move, sender_id: int):
	if sender_id == -1:
		return
	if finished:
		if turn == self.turn:
			finished_players.append(sender_id)
			emit_signal("player_finished", sender_id, turn, move)
			if is_completed_by_all():
				emit_signal("turn_completed", turn)
	else:
		emit_signal("player_move", sender_id, turn, move)