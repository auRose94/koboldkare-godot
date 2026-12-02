extends Area3D

@export var sounds: Array[AudioStreamPlayer3D] = []
@export var delay_start: float = 0.0
@export var interval_between: float = 1.5
@export var random_delay_up_to_random: float = 1.0
@export var random_delay_start_add: float = 0.3

var play: bool = false
var looping: bool = false


func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if sounds.is_empty():
		return
	if delay_start > 0.0:
		await get_tree().create_timer(delay_start).timeout
	if play:
		_start_looping()


# Only play sounds when a player is in range to hear them.
func _on_body_entered(body: Node) -> void:
	if not play and body != null and body.is_in_group("player"):
		play = true
		_start_looping()


func _on_body_exited(body: Node) -> void:
	if play and body != null and body.is_in_group("player"):
		play = false


func _start_looping() -> void:
	if looping or not play:
		return
	looping = true
	_loop_plays()


## Loops ambient sounds until the player leaves range.
func _loop_plays() -> void:
	while play:
		var sound: AudioStreamPlayer3D = sounds.pick_random()
		if sound:
			sound.play()
		await get_tree().create_timer(interval_between + randf_range(0.0, random_delay_up_to_random)).timeout
	looping = false
