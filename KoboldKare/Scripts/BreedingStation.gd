extends Area3D
class_name BreedingStation

@export var breeding_sprite: Texture2D
@export var animation_stations: Array[AnimationStation] = []
@export var constructed: bool = false

func _ready():
	# No initialization needed for now
	pass

func get_sprite(kobold: Node) -> Texture2D:
	return breeding_sprite

func can_use(kobold: Node) -> bool:
	if not constructed:
		return false
	for station in animation_stations:
		if station.info.user == null:
			return true
	return false

func local_use(kobold: Node) -> void:
	for i in range(animation_stations.size()):
		if animation_stations[i].info.user == null:
			animation_stations[i].begin_animation(kobold)
			break

func get_animation_stations() -> Array[AnimationStation]:
	return animation_stations
