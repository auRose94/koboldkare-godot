extends Button

enum EventType { HOVER, CLICK }

const SCALE_FACTOR: float = 1.05
const SCALE_DURATION: float = 0.2

@export var on_button_press: Array[Callable] = []

var default_local_scale: Vector2
var last_event: EventType = EventType.HOVER
var tween: Tween


func _ready() -> void:
	default_local_scale = scale
	pressed.connect(_on_pressed)
	mouse_entered.connect(_on_pointer_enter)
	mouse_exited.connect(_on_pointer_exit)
	focus_entered.connect(_on_select)
	focus_exited.connect(_on_deselect)


func _exit_tree() -> void:
	scale = default_local_scale


func _on_pressed() -> void:
	if not disabled:
		last_event = EventType.CLICK
		_play_sfx()
		for response in on_button_press:
			response.call(self)


func _on_pointer_enter() -> void:
	if disabled:
		return
	_stop_tween()
	_tween_scale(default_local_scale * SCALE_FACTOR)
	last_event = EventType.HOVER
	_play_sfx()


func _on_pointer_exit() -> void:
	if disabled:
		return
	_stop_tween()
	_tween_scale(default_local_scale)


func _on_select() -> void:
	if disabled:
		return
	_stop_tween()
	_tween_scale(default_local_scale * SCALE_FACTOR)
	last_event = EventType.HOVER
	_play_sfx()


func _on_deselect() -> void:
	if disabled:
		return
	_stop_tween()
	_tween_scale(default_local_scale)


func _play_sfx() -> void:
	var game_manager = get_node_or_null("/root/GameManager")
	if game_manager:
		game_manager.play_ui_sfx(self, last_event)


func _stop_tween() -> void:
	if tween and tween.is_valid():
		tween.kill()


func _tween_scale(target_scale: Vector2) -> void:
	tween = create_tween()
	tween.tween_property(self, "scale", target_scale, SCALE_DURATION)