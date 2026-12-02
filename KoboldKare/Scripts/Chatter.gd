extends Node3D

@export var chat_text: Label
@export var text_speed_per_character: float = 0.1
@export var min_text_timeout: float = 2.0
@export var yowls: AudioStreamPlayer3D

var _display_message_timer: SceneTreeTimer
var _display_tween: Tween

func set_text_output(new_chat_text: Label) -> void:
	chat_text = new_chat_text

func set_yowl_pack(new_pack: AudioStreamPlayer3D) -> void:
	yowls = new_pack

func display_message(message: String, duration: float) -> void:
	# Cancel any ongoing display
	if _display_tween:
		_display_tween.kill()
	if _display_message_timer:
		_display_message_timer.timeout.disconnect(_on_display_timeout)
	
	# Play yowl sound
	if yowls:
		yowls.play()
	
	# Set text and make it visible
	chat_text.text = message
	chat_text.modulate.a = 1.0
	
	# Calculate total display time
	var total_duration = max(duration, min_text_timeout) + message.length() * text_speed_per_character
	
	# Start timer for fade-out
	_display_message_timer = get_tree().create_timer(total_duration)
	_display_message_timer.timeout.connect(_on_display_timeout)

func _on_display_timeout() -> void:
	# Fade out over 1 second
	_display_tween = create_tween()
	_display_tween.tween_property(chat_text, "modulate:a", 0.0, 1.0)
	_display_tween.tween_callback(_on_fade_complete)

func _on_fade_complete() -> void:
	chat_text.modulate.a = 0.0
	_display_tween = null
