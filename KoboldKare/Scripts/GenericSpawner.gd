extends Node3D

@export var possible_spawns: Array[PackedScene] = []
@export var spawn_on_load: bool = false
@export var min_respawn_time: float = 60.0
@export var max_respawn_time: float = 360.0

var last_spawned: Node3D = null
var _timer: Timer

func _ready():
	if possible_spawns.size() == 0:
		push_warning("Spawner without anything to spawn...")
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)
	if spawn_on_load:
		spawn()
	_start_timer()

func _start_timer():
	var wait_time = randf_range(min_respawn_time, max_respawn_time)
	_timer.start(wait_time)

func _on_timer_timeout():
	spawn()
	_start_timer()

func spawn():
	if last_spawned != null and last_spawned.global_position.distance_to(global_position) < 1.0:
		return
	if possible_spawns.size() == 0:
		return
	var random_scene = possible_spawns[randi() % possible_spawns.size()]
	last_spawned = random_scene.instantiate()
	add_child(last_spawned)
	last_spawned.global_position = global_position
	last_spawned.global_rotation = global_rotation
