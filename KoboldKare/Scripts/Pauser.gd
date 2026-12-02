extends Node
class_name Pauser
# Port of Unity Pauser: static singleton + a `pauseChanged` event.
# Unity pauses via Time.timeScale = 0; the Godot engine equivalent is pausing
# the scene tree (UI runs in a PROCESS_MODE_ALWAYS subtree, the world freezes).

signal paused(is_paused: bool)

static var instance: Pauser = null
static var _current_pause_state: bool = false

static func get_paused() -> bool:
	return _current_pause_state

static func set_paused(new_value: bool) -> void:
	if _current_pause_state != new_value:
		_current_pause_state = new_value
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			tree.paused = new_value
		if instance != null:
			instance.paused.emit(new_value)

static func toggle_pause() -> void:
	set_paused(not _current_pause_state)

func _ready() -> void:
	instance = self

func _exit_tree() -> void:
	if instance == self:
		instance = null
