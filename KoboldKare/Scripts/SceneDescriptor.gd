extends Node3D
class_name SceneDescriptor
## SceneDescriptor - Ported from Unity C# script.
## Handles singleton pattern, spawn location selection, and orbit camera creation.

# Singleton instance
static var _instance: SceneDescriptor = null

# Exported properties
@export var spawn_locations: Array[Node3D] = []
@export var can_grab_fly: bool = true
@export var base_camera_configuration: Resource = null  # Optional resource for camera config

# References to required components (optional, can be left empty)
@export var objective_manager: Node = null
@export var play_area_enforcer: Node = null
@export var occlusion_area: Node = null
@export var music_manager: Node = null
@export var day_night_cycle: Node = null
@export var cloud_pool: Node = null

func _ready() -> void:
	# Singleton enforcement
	if _instance == null:
		_instance = self
	else:
		queue_free()
		return

	# Create orbit camera pivot and camera
	var pivot := Node3D.new()
	pivot.name = "OrbitCameraPivot"
	add_child(pivot)

	var camera := Camera3D.new()
	camera.name = "OrbitCamera"
	camera.current = true
	pivot.add_child(camera)

	# Add audio listener to camera
	var listener := AudioListener3D.new()
	listener.name = "AudioListener"
	camera.add_child(listener)

	# If a camera configuration resource is provided, apply it
	if base_camera_configuration:
		_apply_camera_configuration(camera, base_camera_configuration)

	# Note: In the original, this also created a CameraConfigurationListener and added configurations.
	# For simplicity, we rely on the camera's default settings or the provided resource.

func _apply_camera_configuration(camera: Camera3D, config: Resource) -> void:
	# Apply camera settings from a configuration resource if available.
	var props = config.get_property_list()
	for p in props:
		match p.name:
			"fov":
				camera.fov = config.fov
			"near":
				camera.near = config.near
			"far":
				camera.far = config.far
			"current":
				camera.current = config.current

## Returns a dictionary with "position" (Vector3) and "rotation" (Quaternion) for spawning.
static func get_spawn_location_and_rotation() -> Dictionary:
	if _instance == null or _instance.spawn_locations.is_empty():
		# Fallback to a node named "PlayerSpawn" if present
		var spawn_node := (Engine.get_main_loop() as SceneTree).get_first_node_in_group("PlayerSpawn")  # Assuming group set
		if spawn_node:
			return {
				"position": spawn_node.global_position,
				"rotation": spawn_node.global_transform.basis.get_rotation_quaternion()
			}
		else:
			return {
				"position": Vector3.ZERO,
				"rotation": Quaternion.IDENTITY
			}
	else:
		var t: Node3D = _instance.spawn_locations[randi() % _instance.spawn_locations.size()]
		var forward: Vector3 = t.global_transform.basis.z
		forward.y = 0.0
		if forward.length() == 0.0:
			forward = Vector3.FORWARD
		forward = forward.normalized()
		var rotation := Quaternion(Vector3.FORWARD, forward)  # FromToRotation equivalent
		return {
			"position": t.global_position,
			"rotation": rotation
		}

## Returns whether the player can grab and fly.
static func can_grab_fly_static() -> bool:
	return _instance == null or _instance.can_grab_fly