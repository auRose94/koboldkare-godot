extends Node3D
# FreezerDoor.gd
# Ported from Unity C# FreezerDoor script to Godot 4 GDScript.
# Simplified for single-player: removed Photon networking and IPunObservable.

signal midnight

@export var ice_cube_scene: PackedScene
@export var should_spawn_ice_cube: bool = false

var ice_cube_spawned: bool = false

func _ready():
	# Equivalent to Start()
	pass

func use():
	# Called when the player interacts with the door
	if should_spawn_ice_cube and not ice_cube_spawned:
		ice_cube_spawned = true
		_spawn_ice_cube()

func _on_midnight():
	# Reset the ice cube spawn flag at midnight
	ice_cube_spawned = false

func _spawn_ice_cube():
	if ice_cube_scene:
		var ice = ice_cube_scene.instantiate()
		ice.global_position = global_position
		get_parent().add_child(ice)

func load_data(data: Dictionary) -> void:
	# Load saved data
	should_spawn_ice_cube = data.get("should_spawn_ice_cube", false)
	ice_cube_spawned = data.get("ice_cube_spawned", false)

func save_data() -> Dictionary:
	# Save data
	return {
		"should_spawn_ice_cube": should_spawn_ice_cube,
		"ice_cube_spawned": ice_cube_spawned
	}

# Optional: handle validation in editor
func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		# Similar to OnValidate
		pass
