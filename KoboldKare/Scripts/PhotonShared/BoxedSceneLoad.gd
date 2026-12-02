class_name BoxedSceneLoad
extends RefCounted

signal completed

enum Source { NONE, THREADED, DIRECT }

var source: Source = Source.NONE
var resource_path: String = ""
var direct_scene: PackedScene = null
var _is_done: bool = false
var _progress: float = 0.0

func _init() -> void:
	pass

func start_load(path: String, use_threaded: bool = false) -> void:
	resource_path = path
	source = Source.DIRECT if not use_threaded else Source.THREADED

func progress() -> float:
	return 1.0 if _is_done else _progress

func is_done() -> bool:
	return _is_done

func get_scene() -> PackedScene:
	return direct_scene

func _finish() -> void:
	_is_done = true
	_progress = 1.0
	completed.emit()