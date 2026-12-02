extends Area3D

enum AudioReverbPreset {
	OFF,
	GENERIC,
	PADDEDCELL,
	ROOM,
	BATHROOM,
	LIVINGROOM,
	STONEROOM,
	AUDITORIUM,
	CONCERTHALL,
	CAVE,
	ARENA,
	HANGAR,
	CARPETEDHALLWAY,
	HALLWAY,
	STONECORRIDOR,
	ALLEY,
	FOREST,
	CITY,
	MOUNTAINS,
	QUARRY,
	PLAIN,
	PARKINGLOT,
	SEWERPIPE,
	UNDERWATER,
	DRUGGED,
	DIZZY,
	PSYCHOTIC
}

@export var preset: AudioReverbPreset = AudioReverbPreset.GENERIC
@export_range(0.01, 10.0) var fade_distance: float = 1.0
@export var shape: CollisionShape3D
@export var reverb_priority: int = 0

var data: Dictionary = {}

func _ready():
	# In Unity, this created an AudioReverbZone and stored data, then destroyed it.
	# In Godot, we store the parameters for later use.
	data = {
		"preset": preset,
		"min_distance": 0.0,
		"max_distance": 0.0,
		"fade_distance": fade_distance,
		"priority": priority
	}
	# Ensure the area is monitoring for bodies.
	monitoring = true
	monitorable = false