extends CharacterBody3D

@export var max_volume: float = 1.0

var scrape_sound_output: AudioStreamPlayer3D
var sound_delay: float = 0.2
var last_sound_time: float = 0.0

var body: CharacterBody3D


func _ready():
	body = self
	if scrape_sound_output == null:
		scrape_sound_output = AudioStreamPlayer3D.new()
		add_child(scrape_sound_output)
	body.body_entered.connect(_on_body_entered)


func _on_body_entered(p_body: Node) -> void:
	# Handle the initial contact and play the impact / scrape sound.
	if p_body == null or scrape_sound_output == null:
		return

	var now: float = Engine.get_physics_frames()
	if last_sound_time != 0.0 and now - last_sound_time < sound_delay:
		return
	last_sound_time = now

	var magnitude: float = 0.0
	if p_body is CharacterBody3D:
		magnitude = (p_body as CharacterBody3D).get_real_velocity().length()
	elif p_body is RigidBody3D:
		magnitude = (p_body as RigidBody3D).linear_velocity.length()

	var volume: float = clampf(magnitude / max_volume, 0.0, 1.0) if max_volume > 0.0 else 1.0
	scrape_sound_output.volume_db = linear_to_db(volume)
	if not scrape_sound_output.playing:
		scrape_sound_output.play()
