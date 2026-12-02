extends Control
class_name ObjectiveUIDisplay

@export var star_image : TextureRect
@export var scroll_animator : AnimationPlayer
@export var title_label : Label
@export var description_label : Label
@export var paper_rustle_stream : AudioStream

var paper_rustle_player : AudioStreamPlayer
const ROLLOUT_ANIM = "Rollout"

func _ready() -> void:
	# Setup audio player if not already
	if not paper_rustle_player:
		paper_rustle_player = AudioStreamPlayer.new()
		add_child(paper_rustle_player)
		paper_rustle_player.stream = paper_rustle_stream
		paper_rustle_player.autoplay = false

	# Connect to objective manager signals
	if Engine.has_singleton("ObjectiveManager"):
		var om = Engine.get_singleton("ObjectiveManager")
		om.connect("objective_swapped", Callable(self, "_on_objective_swapped"))
		om.connect("objective_updated", Callable(self, "_on_objective_updated"))

	# Initialize with current objective
	if Engine.has_singleton("ObjectiveManager"):
		var om = Engine.get_singleton("ObjectiveManager")
		_on_objective_swapped(om.current_objective)

func _exit_tree() -> void:
	# Disconnect signals
	if Engine.has_singleton("ObjectiveManager"):
		var om = Engine.get_singleton("ObjectiveManager")
		om.disconnect("objective_swapped", Callable(self, "_on_objective_swapped"))
		om.disconnect("objective_updated", Callable(self, "_on_objective_updated"))

func _on_objective_updated(objective) -> void:
	if not objective:
		return
	title_label.text = objective.get_title()
	description_label.text = objective.get_text_body()

func _on_objective_swapped(objective) -> void:
	if is_visible_in_tree():
		# Start swap coroutine
		await _objective_swap_routine(objective)
	else:
		if not objective:
			scroll_animator.play_backwards(ROLLOUT_ANIM)
		else:
			title_label.text = objective.get_title()
			description_label.text = objective.get_text_body()
			star_image.visible = not objective.auto_advance
			scroll_animator.play(ROLLOUT_ANIM)

func _objective_swap_routine(objective) -> void:
	if not objective:
		scroll_animator.play_backwards(ROLLOUT_ANIM)
		return

	if scroll_animator.is_playing():
		scroll_animator.stop()
		await get_tree().create_timer(1.5).timeout

	scroll_animator.play(ROLLOUT_ANIM)

	star_image.visible = not objective.auto_advance
	title_label.text = objective.get_title()
	description_label.text = objective.get_text_body()

	paper_rustle_player.volume_db = 0
	paper_rustle_player.play()
	await get_tree().create_timer(paper_rustle_player.stream.get_length() + 0.1).timeout
	paper_rustle_player.stop()