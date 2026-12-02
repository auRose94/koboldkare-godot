extends Control

@export var target_label : Label
var fade_out_timer : Timer

func _ready() -> void:
	# Create a timer for the fade out coroutine
	fade_out_timer = Timer.new()
	add_child(fade_out_timer)
	fade_out_timer.one_shot = true
	fade_out_timer.wait_time = 0.01

func update_text(value: float) -> void:
	if str(value).length() > 4:
		target_label.text = "%.2f" % value
	else:
		target_label.text = str(value)

	# Ensure the control is visible and start fade out coroutine
	modulate.a = 1.0
	fade_out_timer.stop()
	fade_out_timer.start(2.0)  # wait for 2 seconds before starting fade

func _on_Timer_timeout() -> void:
	_fade_out()

func _fade_out() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_LINEAR)
	await tween.finished