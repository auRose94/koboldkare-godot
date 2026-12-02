class_name Inflatable
extends RefCounted

signal changed(new_value: float)

var current_size: float = 0.0
var target_size: float = 0.0
var tween_running: bool = false
var bounce: InflatableCurve
var listeners: Array[InflatableListener] = []
var initialized: bool = false

func get_inflatable_listeners() -> Array[InflatableListener]:
	return listeners

func set_size(new_size: float, tweener: Node) -> void:
	if not initialized:
		push_error("Inflatable wasn't initialized.")
		return
	if tweener != null and tweener.is_inside_tree():
		target_size = new_size
		if not tween_running:
			tween_running = true
			_start_tween(tweener)
	else:
		set_size_instant(new_size)

func set_size_instant(new_size: float) -> void:
	for listener in listeners:
		listener.on_size_changed(new_size)

func on_enable() -> void:
	for listener in listeners:
		listener.on_enable()
	initialized = true

func get_size() -> float:
	return target_size

func _start_tween(tweener: Node) -> void:
	var start_size: float = current_size
	var duration: float = bounce.get_bounce_duration()
	var tween: Tween = tweener.create_tween()
	tween.tween_method(
		func(t: float) -> void:
			current_size = lerpf(start_size, target_size, bounce.evaluate_curve(t))
			for listener in listeners:
				listener.on_size_changed(current_size)
			changed.emit(current_size),
		0.0,
		1.0,
		duration
	)
	tween.tween_callback(_on_tween_finished)

func _on_tween_finished() -> void:
	current_size = target_size
	for listener in listeners:
		listener.on_size_changed(current_size)
	changed.emit(current_size)
	tween_running = false

func add_listener(listener: InflatableListener) -> void:
	if initialized:
		listener.on_enable()
		listener.on_size_changed(current_size)
	listeners.append(listener)