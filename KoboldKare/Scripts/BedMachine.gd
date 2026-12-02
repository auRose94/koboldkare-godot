extends Node3D
class_name BedMachine

# Original Unity script: BedMachine.cs
# Simplified for single-player Godot 4, networking removed.

var sleeping_sprite: Texture2D
var stations: Array[AnimationStation] = []
var max_energy: float = 3.0
var energy_grant_period: float = 1.0

func _ready():
	# Initialize any needed resources
	pass

func get_sprite(kobold: Kobold) -> Texture2D:
	return sleeping_sprite

func can_use(kobold: Kobold) -> bool:
	if kobold.get_energy() >= max_energy:
		return false
	for station in stations:
		if station.info.user == null:
			return true
	return false

func local_use(kobold: Kobold):
	# Find first empty station and start animation
	for i in range(stations.size()):
		if stations[i].info.user == null:
			kobold.begin_animation(stations[i])
			break
	# Start the sleep routine as a coroutine
	_sleep_routine(kobold)

func _sleep_routine(kobold: Kobold):
	var still_sleeping = true
	var start_stimulation = kobold.stimulation
	while kobold != null and still_sleeping and kobold.get_energy() < max_energy:
		await get_tree().create_timer(energy_grant_period).timeout
		if kobold.get_energy() < max_energy:
			kobold.set_energy(min(kobold.get_energy() + 0.2, max_energy))
			kobold.stimulation = move_toward(start_stimulation, 0.0, 1.0)
		still_sleeping = false
		for station in get_animation_stations():
			if station.info.user == kobold:
				still_sleeping = true
	if still_sleeping:
		kobold.stop_animation()

func get_animation_stations() -> Array[AnimationStation]:
	return stations
