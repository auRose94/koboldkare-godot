extends Node
## CountdownTimer - a simple countdown timer for single-player Godot.
## Replaces the original Unity Photon-based CountdownTimer.
## Emits a signal when the timer expires.

signal countdown_timer_has_expired

## Countdown time in seconds
@export var countdown: float = 5.0

## Reference to a Label for visualizing the countdown
@export var text_label: Label

var is_timer_running: bool = false
var start_time_ms: int = 0

func _ready() -> void:
	if text_label == null:
		push_error("Reference to 'text_label' is not set. Please set a valid reference.")

func _process(_delta: float) -> void:
	if not is_timer_running:
		return

	var remaining = time_remaining()
	if text_label:
		text_label.text = "Game starts in %d seconds" % int(remaining)

	if remaining <= 0.0:
		_on_timer_ends()

## Starts the countdown timer.
func start_timer() -> void:
	start_time_ms = Time.get_ticks_msec()
	is_timer_running = true

## Stops the timer without firing the event.
func stop_timer() -> void:
	is_timer_running = false
	if text_label:
		text_label.text = ""

## Returns the remaining time in seconds.
func time_remaining() -> float:
	if not is_timer_running:
		return 0.0
	var elapsed_ms = Time.get_ticks_msec() - start_time_ms
	return countdown - elapsed_ms / 1000.0

func _on_timer_ends() -> void:
	is_timer_running = false
	if text_label:
		text_label.text = ""
	countdown_timer_has_expired.emit()