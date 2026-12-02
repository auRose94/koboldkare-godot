extends CharacterBody3D
class_name PlayerController

## PlayerController — shared player sub-scene root.
## Loads the body mesh at runtime from @export body_scene_path so each
## scene can specify its own model (Absol, DaddyDeathclaw, etc.).

@export var body_scene_path: String = "res://models/maps/AC/AC_Body_Body.gltf"
@export var step_height: float = 1.4
@export var read_input: bool = false

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var camera: Camera3D = $Camera
@onready var grabber: Node3D = $Grabber

## Reference to the loaded body mesh (set at runtime)
var body_mesh: Node3D = null

## Reference to the loaded body mesh (set at runtime)
var body_mesh: Node3D = null

## Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_load_body_mesh()

## Load the body mesh scene and attach it to the player.
func _load_body_mesh() -> void:
	if body_scene_path.is_empty():
		push_warning("PlayerController: body_scene_path is empty")
		return
	
	var packed_scene: PackedScene = load(body_scene_path)
	if packed_scene == null:
		push_error("PlayerController: failed to load body scene: %s" % body_scene_path)
		return
	
	body_mesh = packed_scene.instantiate()
	if body_mesh != null:
		add_child(body_mesh)
		body_mesh.name = "Body"
		# Preserve the original transform
		body_mesh.transform = Transform3D.IDENTITY
		print("PlayerController: loaded body mesh from %s" % body_scene_path)
	else:
		push_error("PlayerController: failed to instantiate body scene: %s" % body_scene_path)

## Get the camera node (for external access).
func get_camera() -> Camera3D:
	return camera

## Get the grabber node (for external access).
func get_grabber() -> Node3D:
	return grabber

## Get the body mesh node (for external access).
func get_body_mesh() -> Node3D:
	return body_mesh
