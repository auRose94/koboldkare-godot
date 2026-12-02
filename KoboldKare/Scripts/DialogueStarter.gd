extends Node

class_name DialogueStarter

# --- Exported variables (set in the editor) ---
@export var use_sprite : Texture2D
@export var speech_background_bubble : Node   # Unity: a GameObject; any node fits
@export var animator : AnimationPlayer
@export var text_label : Label
@export var audio_player : AudioStreamPlayer3D

# Dialogue info structure: minimum_star_count:int, dialogue:Array[String]
@export var dialogue_infos : Array[Dictionary] = []

var talking : bool = false
var source : AudioStreamPlayer3D

func _ready() -> void:
	# Ensure the audio player is set up
	if not audio_player:
		audio_player = AudioStreamPlayer3D.new()
		add_child(audio_player)
		audio_player.autoplay = false
		audio_player.max_distance = 12.0
		audio_player.volume_db = 0.0
		# Unity used a linear rolloff curve; Godot 4's 3D attenuation covers it.
	source = audio_player

func get_sprite(kobold) -> Texture2D:
	return use_sprite

func can_use(kobold) -> bool:
	return not talking

func use() -> void:
	if not talking:
		talk()

func talk() -> void:
	if talking:
		return
	talking = true
	if speech_background_bubble != null:
		speech_background_bubble.visible = true
	if source != null:
		source.play()
	if animator != null and animator.has_animation("Talk"):
		animator.play("Talk")

	var selected_dialogue : Array[String] = []
	for info in dialogue_infos:
		if get_stars() >= int(info.get("minimum_star_count", 0)):
			selected_dialogue = []
			for line_value in info.get("dialogue", []):
				selected_dialogue.append(str(line_value))
	# Fallback to first entry if none matched
	if selected_dialogue.is_empty():
		if not dialogue_infos.is_empty():
			for line_value in dialogue_infos[0].get("dialogue", []):
				selected_dialogue.append(str(line_value))

	for line in selected_dialogue:
		var target_string : String = line
		text_label.text = target_string
		text_label.visible_characters = 0
		var duration : float = 0.025 * target_string.length()
		var start_time : float = Time.get_ticks_msec() / 1000.0
		while Time.get_ticks_msec() / 1000.0 < start_time + duration:
			var t : float = (Time.get_ticks_msec() / 1000.0 - start_time) / duration
			text_label.visible_characters = int(round(target_string.length() * t))
			if source != null:
				source.play()
			await get_tree().create_timer(0.016).timeout # ~60fps delay
		text_label.visible_characters = target_string.length()
		if source != null:
			source.play()
		await get_tree().create_timer(3.0).timeout
		text_label.text = ""

	if source != null:
		source.stop()
	talking = false
	if speech_background_bubble != null:
		speech_background_bubble.visible = false

# Unity: ObjectiveManager.GetStars() gates per-star dialogue lines.
func get_stars() -> int:
	var objective_manager = ObjectiveManager.instance
	return objective_manager.stars if objective_manager != null else 0