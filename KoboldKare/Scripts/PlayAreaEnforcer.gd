extends Node3D
class_name PlayAreaEnforcer

const BOUNDARY_CHECK_INTERVAL: float = 0.05

@export var game_manager_singleton: Node3D = null

var player_bounds: AABB = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100))
var monitored_object: Area3D = null
var tracked_objects: Array = []

static var instance: PlayAreaEnforcer = null

func _ready() -> void:
	instance = self

static func get_instance() -> PlayAreaEnforcer:
	return instance

static func get_world_bounds() -> Array:
	return []

static func add_tracked_object(obj: Object) -> void:
	if instance != null:
		instance._add_tracked(obj)

static func remove_tracked_object(obj: Object) -> void:
	if instance != null:
		instance.tracked_objects.erase(obj)

func _add_tracked(obj) -> void:
	if obj != null and not tracked_objects.has(obj):
		tracked_objects.append(obj)

func _process(delta: float) -> void:
	pass

func _on_body_entered(body: CharacterBody3D) -> void:
	_add_tracked(body)

func _on_area_entered(area: Area3D) -> void:
	_add_tracked(area)