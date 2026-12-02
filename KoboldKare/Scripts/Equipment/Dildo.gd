extends Node
class_name Dildo

signal dildo_penetrate_start(penetrator, penetrable)
signal dildo_penetrate_end(penetrator, penetrable)

# Static listener lists (C# `public static event DildoPenetrateAction dildoPenetrateStart/dildoPenetrateEnd;`)
static var _penetrate_start_listeners: Array[Callable] = []
static var _penetrate_end_listeners: Array[Callable] = []

static func add_penetrate_start_listener(action: Callable) -> void:
	if action not in _penetrate_start_listeners:
		_penetrate_start_listeners.append(action)

static func remove_penetrate_start_listener(action: Callable) -> void:
	_penetrate_start_listeners.erase(action)

static func add_penetrate_end_listener(action: Callable) -> void:
	if action not in _penetrate_end_listeners:
		_penetrate_end_listeners.append(action)

static func remove_penetrate_end_listener(action: Callable) -> void:
	_penetrate_end_listeners.erase(action)

var listen_penetrator: Node3D

func _enter_tree() -> void:
	listen_penetrator = find_child("Penetrator", true, false)
	if listen_penetrator:
		listen_penetrator.penetration_start.connect(_on_penetration_start)
		listen_penetrator.penetration_end.connect(_on_penetration_end)
	add_to_group("dildo")

func _exit_tree() -> void:
	if listen_penetrator:
		listen_penetrator.penetration_start.disconnect(_on_penetration_start)
		listen_penetrator.penetration_end.disconnect(_on_penetration_end)

func _on_penetration_start(penetrable: Node3D) -> void:
	dildo_penetrate_start.emit(listen_penetrator, penetrable)
	for cb in _penetrate_start_listeners.duplicate():
		cb.call(listen_penetrator, penetrable)

func _on_penetration_end(penetrable: Node3D) -> void:
	dildo_penetrate_end.emit(listen_penetrator, penetrable)
	for cb in _penetrate_end_listeners.duplicate():
		cb.call(listen_penetrator, penetrable)
