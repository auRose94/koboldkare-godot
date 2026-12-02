extends Node
class_name DayNightCycle
# DayNightCycle.gd
# Ported from Unity's DayNightCycle.cs
# Handles periodic metabolization events every 2 seconds.

signal metabolization_triggered(time: float)

static var instance: DayNightCycle = null


static func add_metabolization_listener(action: Callable) -> void:
	if instance != null:
		instance.metabolization_triggered.connect(action)


static func remove_metabolization_listener(action: Callable) -> void:
	if instance != null:
		instance.metabolization_triggered.disconnect(action)


static func bought_alarm_clock() -> bool:
	return false


func _ready() -> void:
	if instance == null or instance == self:
		instance = self
	else:
		queue_free()
		return
	_metabolize_occasionally()


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _metabolize_occasionally() -> void:
	while is_inside_tree() and not is_queued_for_deletion():
		await get_tree().create_timer(2.0).timeout
		if not is_inside_tree() or is_queued_for_deletion():
			break
		metabolization_triggered.emit(2.0)
