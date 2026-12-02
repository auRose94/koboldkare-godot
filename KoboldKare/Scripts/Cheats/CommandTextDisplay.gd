extends Control

@export var output_text: Label
@export var group: Control

var force_visible: bool = false
var wait_time: float = 5.0
var fade_duration: float = 1.0

var _fade_active: bool = false
var _tween: Tween

func _ready() -> void:
	if CheatsProcessor.instance != null:
		CheatsProcessor.instance.output_changed.connect(_on_output_changed)
	else:
		push_error("CheatsProcessor does not have output_changed signal")
	
	# Initialize hidden
	_hide()

func _exit_tree() -> void:
	if CheatsProcessor.instance != null:
		CheatsProcessor.instance.output_changed.disconnect(_on_output_changed)

func _on_output_changed(message: String) -> void:
	output_text.text = message
	_show()
	_start_fade()

func set_force_visible(visible: bool) -> void:
	force_visible = visible
	if visible:
		_show()
		_stop_fade()
	else:
		if is_visible_in_tree():
			_start_fade()
		else:
			_hide()

func _show() -> void:
	_stop_fade()
	group.modulate.a = 1.0
	group.mouse_filter = Control.MOUSE_FILTER_STOP

func _hide() -> void:
	group.modulate.a = 0.0
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _start_fade() -> void:
	_stop_fade()
	_fade_active = true
	_fade_after_wait()

func _fade_after_wait() -> void:
	await get_tree().create_timer(wait_time).timeout
	while force_visible:
		await get_tree().process_frame
	if _fade_active:
		_tween = create_tween()
		_tween.tween_property(group, "modulate:a", 0.0, fade_duration)
		await _tween.finished
		_hide()
	_fade_active = false

func _stop_fade() -> void:
	_fade_active = false
	if _tween:
		_tween.kill()
		_tween = null
